#!/usr/bin/env python3
"""
Initialize memory system database with proper schema.

Usage:
    python scripts/init_memory_db.py
"""
import asyncio
import sys
import os

# Add project root to path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backend.db.memory_models import get_memory_db_manager


async def main():
    """Initialize memory database."""
    print("🚀 Initializing memory system database...")

    try:
        # Get manager and initialize
        mgr = get_memory_db_manager()
        await mgr.initialize()

        print("✅ Memory database initialized successfully!")
        print("\n📊 Created tables:")
        print("  1. user_memories (核心记忆表)")
        print("  2. memory_access_logs (访问日志，按月分区)")
        print("  3. memory_relationships (关系图)")
        print("  4. short_term_memories (短期记忆备份)")
        print("  5. memory_query_logs (检索日志)")
        print("  6. memory_configs (用户配置)")

        print("\n🔧 Next steps:")
        print("  1. Initialize Qdrant: python scripts/init_qdrant.py")
        print("  2. Test connection: curl http://localhost:8000/health")
        print("  3. Start server: python -m uvicorn backend.main:app --reload")

    except Exception as e:
        print(f"❌ Error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)


if __name__ == "__main__":
    asyncio.run(main())
