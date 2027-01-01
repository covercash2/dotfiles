import os
import json
import pytest
import asyncio
import httpx
from unittest.mock import AsyncMock, MagicMock, patch
from src.bridge import MemoryBridge, MemoryEntry, QueryRequest

# --- Mocking constants ---
MOCK_DB_URL = "postgresql://user:pass@localhost/db"
MOCK_OLLAMA_URL = "http://localhost:11434/v1"
MOCK_MODEL = "nomic-embed-text"

@pytest.mark.asyncio
async def test_memory_bridge_logic():
    # 1. Setup Mocks
    # mock_cur is the cursor
    mock_cur = AsyncMock()
    
    # mock_conn is the connection
    mock_conn = MagicMock()
    # It must be awaitable for 'await psycopg.AsyncConnection.connect'
    # So we use an AsyncMock for the connect method
    mock_connect = AsyncMock(return_value=mock_conn)
    # It must be an async context manager for 'async with ... as conn'
    mock_conn.__aenter__ = AsyncMock(return_value=mock_conn)
    mock_conn.__aexit__ = AsyncMock(return_value=None)
    
    # conn.commit() is an async method
    mock_conn.commit = AsyncMock()
    
    # conn.cursor() returns the cursor.
    # Since we're using 'async with conn.cursor() as cur', 
    # the return value of cursor() must be an async context manager.
    mock_cursor_cm = AsyncMock()
    mock_cursor_cm.__aenter__.return_value = mock_cur
    mock_conn.cursor.return_value = mock_cursor_cm
    
    # 2. Patching
    with patch("psycopg.AsyncConnection.connect", mock_connect):
        with patch("httpx.AsyncClient.post") as mock_post:
            # Create a real Response object and a dummy request object
            dummy_request = httpx.Request("POST", "http://localhost:11434/api/embeddings")
            
            def create_response(status_code, json_data):
                return httpx.Response(status_code, json=json_data, request=dummy_request)

            # 3. Test Store
            response_data = {"embedding": [0.1, 0.2, 0.3]}
            mock_post.return_value = create_response(200, response_data)

            bridge = MemoryBridge(MOCK_DB_URL, MOCK_OLLAMA_URL, MOCK_MODEL)
            
            content = "This is a test memory."
            metadata = {"source": "test"}
            await bridge.store(content, metadata)
            
            # Verify Ollama was called
            mock_post.assert_called_once()
            
            # Verify DB was called
            mock_cur.execute.assert_called()
            args = mock_cur.execute.call_args[0]
            assert "INSERT INTO agent_memories" in args[0]
            assert args[1][0] == content
            assert args[1][1] == "[0.1,0.2,0.3]"
            assert args[1][2] == json.dumps(metadata)
            
            # Verify commit was called
            mock_conn.commit.assert_called_once()

            # 4. Test Query
            query_text = "What is this?"
            query_response_data = {"embedding": [0.4, 0.5, 0.6]}
            mock_post.return_value = create_response(200, query_response_data)
            
            # Mock the DB return for the query
            mock_cur.fetchall.return_value = [
                ("memory content", {"meta": "data"}, 0.99)
            ]
            
            results = await bridge.query(query_text, top_k=1)
            
            assert len(results) == 1
            assert results[0]["content"] == "memory content"
            assert results[0]["similarity"] == 0.99

if __name__ == "__main__":
    # Run the test manually for this session
    asyncio.run(test_memory_bridge_logic())
    print("Tests passed successfully!")
