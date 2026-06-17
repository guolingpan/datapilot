#!/usr/bin/env python3
"""
创建管理员账号（首次部署时运行一次）

用法：
    python scripts/create_admin.py
    python scripts/create_admin.py --username admin --password MyPass123 --email admin@company.com

管理员账号创建后，可通过 POST /api/auth/register（需 admin token）创建其他用户。
"""
import argparse
import asyncio
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


async def main():
    parser = argparse.ArgumentParser(description="创建管理员账号")
    parser.add_argument("--username", default="admin",      help="管理员用户名（默认: admin）")
    parser.add_argument("--password", default=None,         help="密码（不填则交互输入）")
    parser.add_argument("--email",    default=None,         help="邮箱（可选）")
    args = parser.parse_args()

    password = args.password
    if not password:
        import getpass
        password = getpass.getpass(f"请输入 '{args.username}' 的密码: ")
        confirm  = getpass.getpass("再次确认密码: ")
        if password != confirm:
            print("❌ 两次密码不一致，已退出。")
            sys.exit(1)

    if len(password) < 6:
        print("❌ 密码长度至少 6 位。")
        sys.exit(1)

    from backend.db.user_store import get_user_db, get_user_by_username, create_user

    db = get_user_db()
    await db.initialize()

    async with db.get_session() as session:
        existing = await get_user_by_username(session, args.username)
        if existing:
            print(f"⚠️  用户 '{args.username}' 已存在（role={existing.role}）。")
            if existing.role != "admin":
                existing.role = "admin"
                await session.commit()
                print(f"✅ 已将 '{args.username}' 角色提升为 admin。")
            return

        user = await create_user(
            session,
            username=args.username,
            password=password,
            email=args.email,
            role="admin",
        )
        print(f"✅ 管理员账号创建成功！")
        print(f"   用户名: {user.username}")
        print(f"   角色:   {user.role}")
        print(f"   ID:     {user.id}")
        print()
        print("现在可以启动后端，访问 POST /api/auth/login 登录。")


if __name__ == "__main__":
    asyncio.run(main())
