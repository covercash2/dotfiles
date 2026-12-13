import json
import os

import httpx
import psycopg
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

# --- Models ---

class MemoryEntry(BaseModel):
    content: str
    metadata: dict[str, any] | None = None

class QueryRequest(BaseModel):
    query: str
    top_k: int = 5

class QueryResponse(BaseModel):
    results: list[dict[str, any]]

# --- Service Implementation ---

class MemoryBridge:
    def __init__(self, db_url: str, ollama_url: str, embedding_model: str):
        self.db_url = db_url
        self.ollama_url = ollama_url
        self.embedding_model = embedding_model

    async def get_embedding(self, text: str) -> list[float]:
        """Calls Ollama to get embeddings."""
        async with httpx.AsyncClient() as client:
            try:
                response = await client.post(
                    f"{self.ollama_url}/api/embeddings",
                    json={"model": self.embedding_model, "prompt": text},
                    timeout=30.0
                )
                response.raise_for_status()
                data = response.json()
                return data["embedding"]
            except httpx.HTTPStatusError as e:
                raise HTTPException(status_code=e.response.status_code, detail=f"Ollama error: {e!s}")
            except (httpx.RequestError, KeyError) as e:
                raise HTTPException(status_code=500, detail=f"Ollama communication error: {e!s}")

    async def store(self, content: str, metadata: dict[str, any] | None = None):
        """Stores content and its embedding in Postgres."""
        embedding = await self.get_embedding(content)
        
        try:
            async with (await psycopg.AsyncConnection.connect(self.db_url)) as conn, \
                       conn.cursor() as cur:
                # metadata is stored as JSONB
                meta_json = json.dumps(metadata) if metadata else "{}"
                await cur.execute(
                    "INSERT INTO agent_memories (content, embedding, metadata) VALUES (%s, %s, %s)",
                    (content, embedding, meta_json)
                )
                await conn.commit()
        except psycopg.Error as e:
            raise HTTPException(status_code=500, detail=f"Database error: {e!s}")
        except (ValueError, TypeError) as e:
            raise HTTPException(status_code=400, detail=f"Invalid data format: {e!s}")

    async def query(self, query_text: str, top_k: int) -> list[dict[str, any]]:
        """Retrieves similar memories via vector search."""
        query_embedding = await self.get_embedding(query_text)
        
        try:
            async with (await psycopg.AsyncConnection.connect(self.db_url)) as conn, \
                       conn.cursor() as cur:
                # Using cosine similarity (1 - <vector, <vector>) or vector <=> operator
                # In pgvector, <=> is cosine distance.
                await cur.execute(
                    """
                    SELECT content, metadata, 1 - (embedding <=> %s) as similarity
                    FROM agent_memories
                    ORDER BY embedding <=> %s
                    LIMIT %s
                    """,
                    (query_embedding, query_embedding, top_k)
                )
                rows = await cur.fetchall()
                
                results = []
                for row in rows:
                    results.append({
                        "content": row[0],
                        "metadata": row[1],
                        "similarity": row[2]
                    })
                return results
        except psycopg.Error as e:
            raise HTTPException(status_code=500, detail=f"Database error: {e!s}")

# --- API ---

app = FastAPI(title="Hermes Memory Bridge")
bridge: MemoryBridge | None = None

@app.on_event("startup")
async def startup_event():
    global bridge
    db_url = os.environ.get("DATABASE_URL")
    ollama_url = os.environ.get("OLLAMA_URL", "http://localhost:11434/v1")
    embedding_model = os.environ.get("EMBEDDING_MODEL", "nomic-embed-text")
    
    if not db_url:
        raise RuntimeError("DATABASE_URL environment variable must be set")
    
    bridge = MemoryBridge(db_url, ollama_url, embedding_model)

@app.post("/store", status_code=201)
async def store_memory(entry: MemoryEntry):
    if not bridge:
        raise HTTPException(status_code=500, detail="Bridge not initialized")
    await bridge.store(entry.content, entry.metadata)
    return {"status": "success"}

@app.post("/query", response_model=QueryResponse)
async def query_memory(req: QueryRequest):
    if not bridge:
        raise HTTPException(status_code=500, detail="Bridge not initialized")
    results = await bridge.query(req.query, req.top_k)
    return QueryResponse(results=results)

@app.get("/health")
async def health_check():
    return {"status": "ok"}

if __name__ == "__main__":
    import uvicorn
    # In production, port/host will be controlled by the service runner
    uvicorn.run(app, host="0.0.0.0", port=8000)
