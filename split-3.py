#!/usr/bin/env python3
"""创建 3-3 到 3-9 分支"""
import subprocess
import os
import re

REPO = "/Users/fuzhengwei/DevOps/WaLiAPI-Python"
os.chdir(REPO)

def run(cmd, check=True):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    if check and r.returncode != 0:
        print(f"ERROR: {cmd}\n{r.stderr}")
        raise Exception(r.stderr)
    return r.stdout

def git_checkout_main():
    run("git checkout main")
    run("git reset --hard origin/main")

def git_create_branch(name):
    run(f"git checkout -b {name}")

def git_rm(path):
    r = subprocess.run(f"git rm -f {path}", shell=True, capture_output=True, text=True)
    return r.returncode == 0

def write_file(path, content):
    with open(path, 'w') as f:
        f.write(content)

def git_add_commit(msg):
    run("git add -A")
    r = subprocess.run("git commit -m '{}'".format(msg), shell=True, capture_output=True, text=True)
    if r.returncode != 0:
        print(f"  (nothing to commit: {r.stderr.strip()})")
    else:
        print(f"  committed: {r.stdout.strip()[:80]}")

def truncate_class(filepath, class_name):
    """截断文件：保留到指定 class 之前"""
    with open(filepath, 'r') as f:
        content = f.read()
    idx = content.find(f"class {class_name}:")
    if idx > 0:
        content = content[:idx].rstrip() + "\n"
        with open(filepath, 'w') as f:
            f.write(content)
        return True
    return False

def truncate_method(filepath, method_signature):
    """截断文件：保留到指定方法之前"""
    with open(filepath, 'r') as f:
        content = f.read()
    idx = content.find(method_signature)
    if idx > 0:
        content = content[:idx].rstrip() + "\n"
        with open(filepath, 'w') as f:
            f.write(content)
        return True
    return False

def remove_class(filepath, class_name):
    """从文件中删除指定 class"""
    with open(filepath, 'r') as f:
        content = f.read()
    # 找到 class 开始位置
    pattern = f"class {class_name}:"
    idx = content.find(pattern)
    if idx < 0:
        return False
    # 找到下一个 class 或文件末尾
    rest = content[idx:]
    # 找下一个顶层 class
    next_class = re.search(r'\nclass \w+:', rest[1:])
    if next_class:
        end = idx + 1 + next_class.start()
        content = content[:idx] + content[end:]
    else:
        content = content[:idx].rstrip() + "\n"
    with open(filepath, 'w') as f:
        f.write(content)
    return True

def remove_mcp_from_routes(filepath):
    """从 routes.py 中删除 mcp 相关行"""
    with open(filepath, 'r') as f:
        content = f.read()
    lines = content.split('\n')
    new_lines = [l for l in lines if 'mcp_router' not in l and 'mcp_router' not in l]
    content = '\n'.join(new_lines)
    with open(filepath, 'w') as f:
        f.write(content)

# ============================================================
# 3-3: kb-model-parser
# ============================================================
print("========== 3-3 kb-model-parser ==========")
git_checkout_main()
git_create_branch("xfg-3-3-kb-model-parser")

git_rm("app/domain/importer.py")
git_rm("app/domain/index_service.py")

# 裁剪 knowledge.py：只保留到 EmbedderService 之前
truncate_class("app/domain/knowledge.py", "EmbedderService")

# 裁剪 kb_service.py：只保留到 ask 方法之前
truncate_method("app/application/services/kb_service.py", "    def ask(")

# container.py
write_file("app/container.py", '''"""Dependency injection container (3-3: +KB model/parser)."""
import logging
from functools import lru_cache
from app.config import config
from app.infrastructure.repositories.channel_repo import ChannelRepository
from app.infrastructure.repositories.log_repo import LogRepository
from app.infrastructure.repositories.security_repo import SecurityRepository
from app.infrastructure.repositories.agent_repo import AgentRepository
from app.infrastructure.repositories.kb_repo import KbRepository
from app.domain.dispatcher import Dispatcher
from app.domain.gateway import GatewayService
from app.domain.security import SecurityScanner
from app.domain.agent_service import AgentChatService
from app.domain.knowledge import TextSplitter
from app.application.services.channel_dashboard import ChannelService, DashboardService
from app.application.services.misc_services import SecurityService, ProxyService, AgentService, McpService
from app.application.services.kb_service import KbService

logger = logging.getLogger(__name__)

class Container:
    def __init__(self):
        self.channel_repo = ChannelRepository()
        self.log_repo = LogRepository()
        self.security_repo = SecurityRepository()
        self.agent_repo = AgentRepository()
        self.kb_repo = KbRepository()
        class StatsRepository:
            def __init__(self, log_repo): self._log_repo = log_repo
            def get_dashboard_stats(self): return self._log_repo.get_dashboard_stats()
        self.stats_repo = StatsRepository(self.log_repo)
        self.dispatcher = Dispatcher(self.channel_repo)
        self.gateway = GatewayService(self.dispatcher, self.channel_repo)
        self.security_scanner = SecurityScanner()
        self.security_settings = config.security
        self.agent_chat = AgentChatService(self.agent_repo, self.channel_repo, self.gateway)
        self.text_splitter = TextSplitter()
        self.channel_service = ChannelService(self.channel_repo, self.gateway)
        self.dashboard_service = DashboardService(self.log_repo, self.stats_repo)
        self.security_service = SecurityService(self.security_repo)
        self.agent_service = AgentService(self.agent_repo, self.agent_chat)
        self.proxy_service = ProxyService(self.gateway, self.security_scanner, self.security_settings, self.log_repo, self.security_repo)
        self.kb_service = KbService(self.kb_repo, None, self.text_splitter, None)

@lru_cache(maxsize=1)
def get_container(): return Container()
''')

# routes.py: 从 main 取，删除 mcp_router 引用
run("git checkout main -- app/api/controllers/routes.py")
remove_mcp_from_routes("app/api/controllers/routes.py")

# main.py
write_file("app/main.py", '''"""WaLiAPI-Python main (3-3)."""
import logging
from pathlib import Path
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from app.config import config
from app.api.middleware.auth import ApiKeyAuthMiddleware
from app.api.controllers.routes import (gateway_router, channel_router, apikey_router, dashboard_router, kb_router, agent_router, security_router)
logging.basicConfig(level=getattr(logging, config.log_level.upper(), logging.INFO), format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger(__name__)
app = FastAPI(title="WaLiAPI-Python", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"], max_age=3600)
app.add_middleware(ApiKeyAuthMiddleware)
app.include_router(gateway_router); app.include_router(channel_router); app.include_router(apikey_router)
app.include_router(dashboard_router); app.include_router(kb_router); app.include_router(agent_router); app.include_router(security_router)
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(status_code=500, content={"code": "0001", "info": str(exc), "data": None})
static_dir = Path(__file__).parent / "static"
if static_dir.exists(): app.mount("/", StaticFiles(directory=str(static_dir), html=True), name="static")
if __name__ == "__main__":
    import uvicorn; uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
''')

# misc_services.py: 从 main 取，删除 McpService
run("git checkout main -- app/application/services/misc_services.py")
remove_class("app/application/services/misc_services.py", "McpService")

git_add_commit("feat: 3-3 知识库数据模型与文档解析 - TextSplitter+KB CRUD+文档上传")
print("✅ xfg-3-3-kb-model-parser")

# ============================================================
# 3-4: kb-embedder-index
# ============================================================
print("========== 3-4 kb-embedder-index ==========")
git_checkout_main()
git_create_branch("xfg-3-4-kb-embedder-index")

git_rm("app/domain/importer.py")

# 裁剪 knowledge.py：保留到 RetrieverService 之前（含 EmbedderService）
truncate_class("app/domain/knowledge.py", "RetrieverService")

# 裁剪 kb_service.py：保留到 ask 之前
truncate_method("app/application/services/kb_service.py", "    def ask(")

# container.py: +embedder
write_file("app/container.py", '''"""Dependency injection container (3-4: +Embedder+Index)."""
import logging
from functools import lru_cache
from app.config import config
from app.infrastructure.repositories.channel_repo import ChannelRepository
from app.infrastructure.repositories.log_repo import LogRepository
from app.infrastructure.repositories.security_repo import SecurityRepository
from app.infrastructure.repositories.agent_repo import AgentRepository
from app.infrastructure.repositories.kb_repo import KbRepository
from app.domain.dispatcher import Dispatcher
from app.domain.gateway import GatewayService
from app.domain.security import SecurityScanner
from app.domain.agent_service import AgentChatService
from app.domain.knowledge import TextSplitter, EmbedderService
from app.application.services.channel_dashboard import ChannelService, DashboardService
from app.application.services.misc_services import SecurityService, ProxyService, AgentService, McpService
from app.application.services.kb_service import KbService

logger = logging.getLogger(__name__)

class Container:
    def __init__(self):
        self.channel_repo = ChannelRepository()
        self.log_repo = LogRepository()
        self.security_repo = SecurityRepository()
        self.agent_repo = AgentRepository()
        self.kb_repo = KbRepository()
        class StatsRepository:
            def __init__(self, log_repo): self._log_repo = log_repo
            def get_dashboard_stats(self): return self._log_repo.get_dashboard_stats()
        self.stats_repo = StatsRepository(self.log_repo)
        self.dispatcher = Dispatcher(self.channel_repo)
        self.gateway = GatewayService(self.dispatcher, self.channel_repo)
        self.security_scanner = SecurityScanner()
        self.security_settings = config.security
        self.agent_chat = AgentChatService(self.agent_repo, self.channel_repo, self.gateway)
        self.text_splitter = TextSplitter()
        self.embedder = EmbedderService(self.dispatcher, self.channel_repo)
        self.channel_service = ChannelService(self.channel_repo, self.gateway)
        self.dashboard_service = DashboardService(self.log_repo, self.stats_repo)
        self.security_service = SecurityService(self.security_repo)
        self.agent_service = AgentService(self.agent_repo, self.agent_chat)
        self.proxy_service = ProxyService(self.gateway, self.security_scanner, self.security_settings, self.log_repo, self.security_repo)
        self.kb_service = KbService(self.kb_repo, None, self.text_splitter, self.embedder)

@lru_cache(maxsize=1)
def get_container(): return Container()
''')

# routes 和 main 同 3-3
run("git checkout main -- app/api/controllers/routes.py")
remove_mcp_from_routes("app/api/controllers/routes.py")
write_file("app/main.py", '''"""WaLiAPI-Python main (3-4)."""
import logging
from pathlib import Path
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from app.config import config
from app.api.middleware.auth import ApiKeyAuthMiddleware
from app.api.controllers.routes import (gateway_router, channel_router, apikey_router, dashboard_router, kb_router, agent_router, security_router)
logging.basicConfig(level=getattr(logging, config.log_level.upper(), logging.INFO), format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger(__name__)
app = FastAPI(title="WaLiAPI-Python", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"], max_age=3600)
app.add_middleware(ApiKeyAuthMiddleware)
app.include_router(gateway_router); app.include_router(channel_router); app.include_router(apikey_router)
app.include_router(dashboard_router); app.include_router(kb_router); app.include_router(agent_router); app.include_router(security_router)
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(status_code=500, content={"code": "0001", "info": str(exc), "data": None})
static_dir = Path(__file__).parent / "static"
if static_dir.exists(): app.mount("/", StaticFiles(directory=str(static_dir), html=True), name="static")
if __name__ == "__main__":
    import uvicorn; uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
''')

# misc_services.py: 从 main 取，删除 McpService
run("git checkout main -- app/application/services/misc_services.py")
remove_class("app/application/services/misc_services.py", "McpService")

git_add_commit("feat: 3-4 向量化与HNSW索引 - EmbedderService+IndexService")
print("✅ xfg-3-4-kb-embedder-index")

# ============================================================
# 3-5: kb-retriever-rag
# ============================================================
print("========== 3-5 kb-retriever-rag ==========")
git_checkout_main()
git_create_branch("xfg-3-5-kb-retriever-rag")

git_rm("app/domain/importer.py")

# knowledge.py 完整（RetrieverService + RagContextBuilder + RagService 都在）
# kb_service.py 完整
# container.py: +retriever +rag
write_file("app/container.py", '''"""Dependency injection container (3-5: +Retriever+RAG)."""
import logging
from functools import lru_cache
from app.config import config
from app.infrastructure.repositories.channel_repo import ChannelRepository
from app.infrastructure.repositories.log_repo import LogRepository
from app.infrastructure.repositories.security_repo import SecurityRepository
from app.infrastructure.repositories.agent_repo import AgentRepository
from app.infrastructure.repositories.kb_repo import KbRepository
from app.domain.dispatcher import Dispatcher
from app.domain.gateway import GatewayService
from app.domain.security import SecurityScanner
from app.domain.agent_service import AgentChatService
from app.domain.knowledge import TextSplitter, EmbedderService, RetrieverService, RagContextBuilder, RagService
from app.application.services.channel_dashboard import ChannelService, DashboardService
from app.application.services.misc_services import SecurityService, ProxyService, AgentService, McpService
from app.application.services.kb_service import KbService

logger = logging.getLogger(__name__)

class Container:
    def __init__(self):
        self.channel_repo = ChannelRepository()
        self.log_repo = LogRepository()
        self.security_repo = SecurityRepository()
        self.agent_repo = AgentRepository()
        self.kb_repo = KbRepository()
        class StatsRepository:
            def __init__(self, log_repo): self._log_repo = log_repo
            def get_dashboard_stats(self): return self._log_repo.get_dashboard_stats()
        self.stats_repo = StatsRepository(self.log_repo)
        self.dispatcher = Dispatcher(self.channel_repo)
        self.gateway = GatewayService(self.dispatcher, self.channel_repo)
        self.security_scanner = SecurityScanner()
        self.security_settings = config.security
        self.agent_chat = AgentChatService(self.agent_repo, self.channel_repo, self.gateway)
        self.text_splitter = TextSplitter()
        self.embedder = EmbedderService(self.dispatcher, self.channel_repo)
        self.retriever = RetrieverService(self.kb_repo, self.embedder)
        self.context_builder = RagContextBuilder()
        self.rag = RagService(self.retriever, self.embedder, self.gateway, self.context_builder)
        self.channel_service = ChannelService(self.channel_repo, self.gateway)
        self.dashboard_service = DashboardService(self.log_repo, self.stats_repo)
        self.security_service = SecurityService(self.security_repo)
        self.agent_service = AgentService(self.agent_repo, self.agent_chat)
        self.proxy_service = ProxyService(self.gateway, self.security_scanner, self.security_settings, self.log_repo, self.security_repo)
        self.kb_service = KbService(self.kb_repo, self.rag, self.text_splitter, self.embedder)

@lru_cache(maxsize=1)
def get_container(): return Container()
''')

# routes.py: 从 main 取，删除 mcp_router
run("git checkout main -- app/api/controllers/routes.py")
remove_mcp_from_routes("app/api/controllers/routes.py")

# main.py: 不含 mcp_router
write_file("app/main.py", '''"""WaLiAPI-Python main (3-5)."""
import logging
from pathlib import Path
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from app.config import config
from app.api.middleware.auth import ApiKeyAuthMiddleware
from app.api.controllers.routes import (gateway_router, channel_router, apikey_router, dashboard_router, kb_router, agent_router, security_router)
logging.basicConfig(level=getattr(logging, config.log_level.upper(), logging.INFO), format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger(__name__)
app = FastAPI(title="WaLiAPI-Python", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"], max_age=3600)
app.add_middleware(ApiKeyAuthMiddleware)
app.include_router(gateway_router); app.include_router(channel_router); app.include_router(apikey_router)
app.include_router(dashboard_router); app.include_router(kb_router); app.include_router(agent_router); app.include_router(security_router)
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(status_code=500, content={"code": "0001", "info": str(exc), "data": None})
static_dir = Path(__file__).parent / "static"
if static_dir.exists(): app.mount("/", StaticFiles(directory=str(static_dir), html=True), name="static")
if __name__ == "__main__":
    import uvicorn; uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
''')

# misc_services.py: 从 main 取，删除 McpService
run("git checkout main -- app/application/services/misc_services.py")
remove_class("app/application/services/misc_services.py", "McpService")

git_add_commit("feat: 3-5 知识库检索与RAG问答 - RetrieverService+RagService+完整KB API")
print("✅ xfg-3-5-kb-retriever-rag")

# ============================================================
# 3-6: mcp-server (完整 main 代码，含 MCP)
# ============================================================
print("========== 3-6 mcp-server ==========")
git_checkout_main()
git_create_branch("xfg-3-6-mcp-server")

git_rm("app/domain/importer.py")

# 完整 container/routes/misc_services/main（从 main 恢复）
run("git checkout main -- app/container.py app/api/controllers/routes.py app/application/services/misc_services.py app/main.py")

git_add_commit("feat: 3-6 MCP Server服务 - McpService+tools/list+tools/call")
print("✅ xfg-3-6-mcp-server")

# ============================================================
# 3-7: frontend-upgrade
# ============================================================
print("========== 3-7 frontend-upgrade ==========")
git_checkout_main()
git_create_branch("xfg-3-7-frontend-upgrade")

git_rm("app/domain/importer.py")

run("git checkout main -- app/container.py app/api/controllers/routes.py app/application/services/misc_services.py app/main.py")
git_add_commit("feat: 3-7 前端增强与自动更新 - 前端页面优化+Dashboard增强")
print("✅ xfg-3-7-frontend-upgrade")

# ============================================================
# 3-8: hybrid-retrieval (完整 main，含 importer)
# ============================================================
print("========== 3-8 hybrid-retrieval ==========")
git_checkout_main()
git_create_branch("xfg-3-8-hybrid-retrieval")

# 不删除任何文件（importer.py 保留）
# 但需要确保不包含 split-branches.sh
if os.path.exists("split-branches.sh"):
    git_rm("split-branches.sh")
if os.path.exists("split-3.py"):
    run("rm -f split-3.py")

git_add_commit("feat: 3-8 混合检索调优 - CJK Bigram+SearchStrategyFactory+多模式检索")
print("✅ xfg-3-8-hybrid-retrieval")

# ============================================================
# 3-9: mcp-dashboard (完整 main)
# ============================================================
print("========== 3-9 mcp-dashboard ==========")
git_checkout_main()
git_create_branch("xfg-3-9-mcp-dashboard")

if os.path.exists("split-branches.sh"):
    git_rm("split-branches.sh")
if os.path.exists("split-3.py"):
    run("rm -f split-3.py")

git_add_commit("feat: 3-9 MCP工具扩展与仪表盘增强 - 完整版本")
print("✅ xfg-3-9-mcp-dashboard")

# ============================================================
# 回到 main
# ============================================================
run("git checkout main")
run("rm -f split-3.py split-branches.sh")

print("\n============================================================")
print("所有 21 个分支创建完成！")
print("============================================================\n")

# 验证
for branch in [
    "xfg-1-1-init-project", "xfg-1-2-database", "xfg-1-3-adaptor", "xfg-1-4-multi-adaptor",
    "xfg-1-5-dispatcher", "xfg-1-6-proxy", "xfg-1-7-server", "xfg-2-1-api-key",
    "xfg-2-2-security-scanner", "xfg-2-3-security-rules", "xfg-2-4-frontend", "xfg-2-5-deploy",
    "xfg-3-1-protocol", "xfg-3-2-service-registry", "xfg-3-3-kb-model-parser",
    "xfg-3-4-kb-embedder-index", "xfg-3-5-kb-retriever-rag", "xfg-3-6-mcp-server",
    "xfg-3-7-frontend-upgrade", "xfg-3-8-hybrid-retrieval", "xfg-3-9-mcp-dashboard",
]:
    r = subprocess.run(f"git ls-tree -r --name-only {branch} | wc -l", shell=True, capture_output=True, text=True)
    total = r.stdout.strip()
    r2 = subprocess.run(f"git ls-tree -r --name-only {branch} -- '*.py' | wc -l", shell=True, capture_output=True, text=True)
    py = r2.stdout.strip()
    print(f"{branch}: total={total}, py={py}")
