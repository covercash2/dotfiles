import asyncio
import argparse
import httpx
import json
import sys
from typing import Optional, Dict, Any

# We need to ensure the current directory is in the path so we can import src
import sys
import os
sys.path.append(os.getcwd())

from src.bridge import MemoryBridge

async def main():
    parser = argparse.ArgumentParser(description="Hermes Memory Bridge CLI")
    subparsers = parser.add_subparsers(dest="command", help="Commands")

    # Store command
    store_parser = subparsers.add_parser("store", help="Store a memory")
    store_parser.add_argument("content", type=str, help="The content to store")
    store_parser.add_argument("--meta", type=str, help="JSON string of metadata")

    # Query command
    query_parser = subparsers.add_parser("query", help="Query memories")
    query_parser.add_argument("query", type=str, help="The query text")
    query_parser.add_argument("--top_k", type=int, default=5, help="Number of results")

    # Health command
    subparsers.add_parser("health", help="Check service health")

    args = parser.parse_args()

    # Environment variables (defaults to local dev settings)
    db_url = os.environ.get("DATABASE_URL", "postgresql://user:pass@localhost/db")
    ollama_url = os.environ.get("OLLAMA_URL", "http://localhost:11434/v1")
    embedding_model = os.environ.get("EMBEDDING_MODEL", "nomic-embed-text")
    api_url = os.environ.get("MEMORY_API_URL", "http://localhost:8000")

    if args.command == "health":
        async with httpx.AsyncClient() as client:
            try:
                resp = await client.get(f"{api_url}/health")
                print(resp.json())
            except Exception as e:
                print(f"Error: {e}")
        return

    if not args.command:
        parser.print_help()
        return

    async with httpx.AsyncClient() as client:
        if args.command == "store":
            metadata = {}
            if args.meta:
                try:
                    metadata = json.loads(args.meta)
                except json.JSONDecodeError:
                    print("Error: Invalid JSON in --meta")
                    sys.exit(1)
            
            payload = {"content": args.content, "metadata": metadata}
            try:
                resp = await client.post(f"{api_url}/store", json=payload)
                resp.raise_for_status()
                print("Successfully stored memory.")
            except Exception as e:
                print(f"Error storing memory: {e}")
                sys.exit(1)

        elif args.command == "query":
            payload = {"query": args.query, "top_k": args.top_k}
            try:
                resp = await client.post(f"{api_url}/query", json=payload)
                resp.raise_for_status()
                results = resp.json().get("results", [])
                
                if not results:
                    print("No matching memories found.")
                    return

                print(f"\nFound {len(results)} results:\n")
                for i, res in enumerate(results, 1):
                    print(f"{i}. [{res['similarity']:.4f}] {res['content']}")
                    if res['metadata']:
                        print(f"   Metadata: {json.dumps(res['metadata'])}")
                    print("-" * 20)
            except Exception as e:
                print(f"Error querying memory: {e}")
                sys.exit(1)

if __name__ == "__main__":
    asyncio.run(main())
