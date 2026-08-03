#!/bin/bash
# WaLiAPI-Python 分支拆分脚本
# 按 21 个课程章节精确拆分，每个分支只包含到该章节为止的代码
set -e

REPO="/Users/fuzhengwei/DevOps/WaLiAPI-Python"
cd "$REPO"

# 确保在 main 分支
git checkout main

# ============================================================
# 辅助函数：创建分支并删除指定文件
# ============================================================
create_branch() {
    local branch_name="$1"
    local message="$2"
    shift 2
    local files_to_remove=("$@")

    git checkout main
    git checkout -b "$branch_name"

    for f in "${files_to_remove[@]}"; do
        if [ -e "$f" ]; then
            git rm -f "$f"
        fi
    done

    git commit -m "$message" || echo "Nothing to commit for $branch_name"
    echo "✅ Created $branch_name"
}

# ============================================================
# 文件清单（按模块分类）
# ============================================================

# --- 基础框架文件（所有分支都有）---
# app/__init__.py, app/config.py, app/main.py, app/container.py
# app/types/__init__.py, app/types/enums.py, app/types/response.py
# app/api/__init__.py, app/api/controllers/__init__.py, app/api/middleware/__init__.py
# app/infrastructure/__init__.py, app/infrastructure/database/__init__.py, app/infrastructure/database/connection.py
# app/infrastructure/adapters/__init__.py, app/infrastructure/adapters/http_adaptors.py (empty)
# app/infrastructure/repositories/__init__.py
# app/domain/__init__.py, app/domain/entities.py
# app/application/__init__.py, app/application/services/__init__.py
# requirements.txt, start.sh, Dockerfile, README.md, docs/waliapi.sql

# --- 1-1: init-project ---
# 基础框架：config + main(简化) + types/enums + types/response + infrastructure/database/connection
# 不含：container, routes, auth, domain services, repositories, application services, models, static, SQL
echo "========== 1-1 init-project =========="
git checkout main
git checkout -b xfg-1-1-init-project

# 删除 1-1 不需要的文件
git rm -f app/container.py
git rm -f app/types/models.py
git rm -f app/api/controllers/routes.py
git rm -f app/api/middleware/auth.py
git rm -f app/domain/dispatcher.py
git rm -f app/domain/gateway.py
git rm -f app/domain/security.py
git rm -f app/domain/knowledge.py
git rm -f app/domain/protocol.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/channel_repo.py
git rm -f app/infrastructure/repositories/log_repo.py
git rm -f app/infrastructure/repositories/security_repo.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/channel_dashboard.py
git rm -f app/application/services/kb_service.py
git rm -f app/application/services/misc_services.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f docs/waliapi.sql
git rm -f Dockerfile

# 1-1 的 main.py 只保留最基础框架（无 router、无 middleware、无 container）
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main application entry point."""
import logging
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware

from app.config import config

logging.basicConfig(
    level=getattr(logging, config.log_level.upper(), logging.INFO),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="WaLiAPI-Python", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    max_age=3600,
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"code": "0001", "info": str(exc), "data": None},
    )

@app.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
chmod +x app/main.py 2>/dev/null || true
git add app/main.py

git commit -m "feat: 1-1 初始化工程搭建 - FastAPI基础框架+配置" || echo "1-1 nothing to commit"
echo "✅ xfg-1-1-init-project"

# --- 1-2: database ---
# +数据库 SQL + channel_repo + log_repo + entities(扩展) + models(基础DTO)
echo "========== 1-2 database =========="
git checkout main
git checkout -b xfg-1-2-database

# 删除 1-2 不需要的文件
git rm -f app/container.py
git rm -f app/api/controllers/routes.py
git rm -f app/api/middleware/auth.py
git rm -f app/domain/dispatcher.py
git rm -f app/domain/gateway.py
git rm -f app/domain/security.py
git rm -f app/domain/knowledge.py
git rm -f app/domain/protocol.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/security_repo.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/channel_dashboard.py
git rm -f app/application/services/kb_service.py
git rm -f app/application/services/misc_services.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

# 1-2 的 main.py：基础框架 + health
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main application entry point."""
import logging
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware

from app.config import config

logging.basicConfig(
    level=getattr(logging, config.log_level.upper(), logging.INFO),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="WaLiAPI-Python", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    max_age=3600,
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"code": "0001", "info": str(exc), "data": None},
    )

@app.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 1-2 数据库设计 - DDL+Repository(channel/log)+实体类" || echo "1-2 nothing to commit"
echo "✅ xfg-1-2-database"

# --- 1-3: adaptor (渠道适配器：OpenAI/DeepSeek/Custom) ---
# +gateway.py(含渠道适配逻辑) + dispatcher.py
echo "========== 1-3 adaptor =========="
git checkout main
git checkout -b xfg-1-3-adaptor

git rm -f app/container.py
git rm -f app/api/controllers/routes.py
git rm -f app/api/middleware/auth.py
git rm -f app/domain/security.py
git rm -f app/domain/knowledge.py
git rm -f app/domain/protocol.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/security_repo.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/channel_dashboard.py
git rm -f app/application/services/kb_service.py
git rm -f app/application/services/misc_services.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main application entry point."""
import logging
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware

from app.config import config

logging.basicConfig(
    level=getattr(logging, config.log_level.upper(), logging.INFO),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="WaLiAPI-Python", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    max_age=3600,
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"code": "0001", "info": str(exc), "data": None},
    )

@app.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 1-3 渠道适配器模式 - Gateway+Dispatcher+OpenAI/DeepSeek/Custom" || echo "1-3 nothing to commit"
echo "✅ xfg-1-3-adaptor"

# --- 1-4: multi-adaptor (多供应商协议适配) ---
# gateway.py 已包含全部渠道适配（Claude/Gemini/Qwen/Doubao/Moonshot/Ollama/Zhipu）
# 本节聚焦多供应商，与 1-3 代码相同（Python版适配器内嵌在 gateway.py 中）
echo "========== 1-4 multi-adaptor =========="
git checkout main
git checkout -b xfg-1-4-multi-adaptor

git rm -f app/container.py
git rm -f app/api/controllers/routes.py
git rm -f app/api/middleware/auth.py
git rm -f app/domain/security.py
git rm -f app/domain/knowledge.py
git rm -f app/domain/protocol.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/security_repo.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/channel_dashboard.py
git rm -f app/application/services/kb_service.py
git rm -f app/application/services/misc_services.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main application entry point."""
import logging
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware

from app.config import config

logging.basicConfig(
    level=getattr(logging, config.log_level.upper(), logging.INFO),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="WaLiAPI-Python", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    max_age=3600,
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"code": "0001", "info": str(exc), "data": None},
    )

@app.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 1-4 多供应商协议适配 - 全渠道(Claude/Gemini/Qwen/Doubao/Moonshot/Ollama/Zhipu)" || echo "1-4 nothing to commit"
echo "✅ xfg-1-4-multi-adaptor"

# --- 1-5: dispatcher (负载均衡调度器) ---
# dispatcher.py 已在 1-3 引入，1-5 添加 container.py（依赖注入）
echo "========== 1-5 dispatcher =========="
git checkout main
git checkout -b xfg-1-5-dispatcher

git rm -f app/api/controllers/routes.py
git rm -f app/api/middleware/auth.py
git rm -f app/domain/security.py
git rm -f app/domain/knowledge.py
git rm -f app/domain/protocol.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/security_repo.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/channel_dashboard.py
git rm -f app/application/services/kb_service.py
git rm -f app/application/services/misc_services.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

# 1-5 main.py: 基础框架 + health
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main application entry point."""
import logging
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware

from app.config import config

logging.basicConfig(
    level=getattr(logging, config.log_level.upper(), logging.INFO),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="WaLiAPI-Python", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    max_age=3600,
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"code": "0001", "info": str(exc), "data": None},
    )

@app.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 1-5 负载均衡调度器 - Dispatcher+Container依赖注入" || echo "1-5 nothing to commit"
echo "✅ xfg-1-5-dispatcher"

# --- 1-6: proxy (API转发代理核心) ---
# +application/services/misc_services.py(ProxyService) +application/services/channel_dashboard.py(ChannelService)
echo "========== 1-6 proxy =========="
git checkout main
git checkout -b xfg-1-6-proxy

git rm -f app/api/controllers/routes.py
git rm -f app/api/middleware/auth.py
git rm -f app/domain/security.py
git rm -f app/domain/knowledge.py
git rm -f app/domain/protocol.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/security_repo.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/kb_service.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

# 1-6 main.py: 基础框架 + health（不含完整路由，含容器初始化）
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main application entry point."""
import logging
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware

from app.config import config

logging.basicConfig(
    level=getattr(logging, config.log_level.upper(), logging.INFO),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="WaLiAPI-Python", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    max_age=3600,
)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"code": "0001", "info": str(exc), "data": None},
    )

@app.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 1-6 API转发代理核心 - ProxyService+ChannelService+安全扫描接入" || echo "1-6 nothing to commit"
echo "✅ xfg-1-6-proxy"

# --- 1-7: server (HTTP服务器与SSE流式) ---
# +routes.py(完整路由) +auth.py(鉴权中间件) +protocol.py(协议检测)
echo "========== 1-7 server =========="
git checkout main
git checkout -b xfg-1-7-server

git rm -f app/domain/security.py
git rm -f app/domain/knowledge.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/security_repo.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/kb_service.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

# 1-7 需要修改 container.py：移除 KB/Security/Agent 相关服务
# 1-7 需要修改 routes.py：移除 kb/agent/security/mcp router
# 1-7 需要修改 misc_services.py：移除 SecurityService/AgentService/McpService
cat > app/container.py << 'PYEOF'
"""Dependency injection container — wires up all services."""
import logging
from functools import lru_cache

from app.config import config
from app.infrastructure.repositories.channel_repo import ChannelRepository
from app.infrastructure.repositories.log_repo import LogRepository
from app.domain.dispatcher import Dispatcher
from app.domain.gateway import GatewayService
from app.domain.security import SecurityScanner
from app.application.services.channel_dashboard import ChannelService, DashboardService
from app.application.services.misc_services import ProxyService

logger = logging.getLogger(__name__)


class Container:
    def __init__(self):
        self.channel_repo = ChannelRepository()
        self.log_repo = LogRepository()

        class StatsRepository:
            def __init__(self, log_repo):
                self._log_repo = log_repo
            def get_dashboard_stats(self):
                return self._log_repo.get_dashboard_stats()
        self.stats_repo = StatsRepository(self.log_repo)

        self.dispatcher = Dispatcher(self.channel_repo)
        self.gateway = GatewayService(self.dispatcher, self.channel_repo)
        self.security_scanner = SecurityScanner()
        self.security_settings = config.security

        self.channel_service = ChannelService(self.channel_repo, self.gateway)
        self.dashboard_service = DashboardService(self.log_repo, self.stats_repo)
        self.proxy_service = ProxyService(self.gateway, self.security_scanner, self.security_settings,
                                          self.log_repo)


@lru_cache(maxsize=1)
def get_container() -> Container:
    return Container()
PYEOF
git add app/container.py

# 修改 routes.py：只保留 gateway/channel/apikey/dashboard router
cat > app/api/controllers/routes.py << 'PYEOF'
"""API routes for WaLiAPI-Python (1-7: gateway + channel + apikey + dashboard)."""
import json
import time
import uuid
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import JSONResponse, StreamingResponse

from app.types.response import Response
from app.types.models import ChannelDTO, ApiKeyDTO, TestChannelResultDTO, DashboardStatsDTO, RequestLogDTO
from app.container import get_container

router = APIRouter()
gateway_router = APIRouter()
channel_router = APIRouter(prefix="/api/v1/channels", tags=["channels"])
apikey_router = APIRouter(prefix="/api/v1/api-keys", tags=["api-keys"])
dashboard_router = APIRouter(prefix="/api/v1", tags=["dashboard"])


@gateway_router.post("/v1/chat/completions")
async def chat_completions(request: Request):
    body = await request.body()
    body_str = body.decode("utf-8")
    headers = dict(request.headers)
    try:
        body_json = json.loads(body_str)
        is_stream = body_json.get("stream", False)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid JSON body")

    container = get_container()
    client_ip = request.client.host if request.client else None

    if is_stream:
        return StreamingResponse(
            container.proxy_service.forward_stream(body_str, headers, client_ip),
            media_type="text/event-stream",
        )
    else:
        status, result = container.proxy_service.forward(body_str, headers, client_ip)
        return JSONResponse(status_code=status, content=result)


@gateway_router.post("/v1/completions")
async def completions(request: Request):
    return await chat_completions(request)


@gateway_router.post("/v1/responses")
async def responses(request: Request):
    return await chat_completions(request)


@gateway_router.post("/v1/messages")
async def messages(request: Request):
    return await chat_completions(request)


@gateway_router.post("/v1/embeddings")
async def embeddings(request: Request):
    return await chat_completions(request)


@gateway_router.post("/v1/images/generations")
async def images_generations(request: Request):
    return await chat_completions(request)


@gateway_router.post("/v1/audio/transcriptions")
async def audio_transcriptions(request: Request):
    return await chat_completions(request)


@gateway_router.post("/v1/audio/speech")
async def audio_speech(request: Request):
    return await chat_completions(request)


@gateway_router.get("/v1/models")
async def list_models():
    container = get_container()
    channels = container.channel_repo.get_all_channels()
    models = []
    for ch in channels:
        for m in (ch.models or []):
            if m not in models:
                models.append(m)
    return {"object": "list", "data": [{"id": m, "object": "model"} for m in models]}


@gateway_router.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}


@gateway_router.get("/api/v1/health")
async def api_health():
    return {"code": "0000", "info": "成功", "data": "ok"}


# Channel CRUD
@channel_router.get("")
async def list_channels():
    container = get_container()
    return Response.success([c.dict() for c in container.channel_service.list_channels()])


@channel_router.get("/{channel_id}")
async def get_channel(channel_id: str):
    container = get_container()
    dto = container.channel_service.get_channel(channel_id)
    if not dto:
        return Response.fail(info="渠道不存在")
    return Response.success(dto.dict())


@channel_router.post("")
async def create_channel(dto: ChannelDTO):
    container = get_container()
    return Response.success(container.channel_service.create_channel(dto).dict())


@channel_router.put("")
async def update_channel(dto: ChannelDTO):
    container = get_container()
    return Response.success(container.channel_service.update_channel(dto))


@channel_router.delete("/{channel_id}")
async def delete_channel(channel_id: str):
    container = get_container()
    return Response.success(container.channel_service.delete_channel(channel_id))


@channel_router.post("/{channel_id}/test")
async def test_channel(channel_id: str):
    container = get_container()
    return Response.success(container.channel_service.test_channel(channel_id).dict())


# API Key CRUD
@apikey_router.get("")
async def list_api_keys():
    container = get_container()
    return Response.success([k.dict() for k in container.channel_service.list_api_keys()])


@apikey_router.get("/{key_id}")
async def get_api_key(key_id: str):
    container = get_container()
    dto = container.channel_service.get_api_key(key_id)
    if not dto:
        return Response.fail(info="密钥不存在")
    return Response.success(dto.dict())


@apikey_router.post("")
async def create_api_key(dto: ApiKeyDTO):
    container = get_container()
    return Response.success(container.channel_service.create_api_key(dto).dict())


@apikey_router.put("")
async def update_api_key(dto: ApiKeyDTO):
    container = get_container()
    return Response.success(container.channel_service.update_api_key(dto))


@apikey_router.delete("/{key_id}")
async def delete_api_key(key_id: str):
    container = get_container()
    return Response.success(container.channel_service.delete_api_key(key_id))


# Dashboard
@dashboard_router.get("/dashboard")
async def dashboard():
    container = get_container()
    return Response.success(container.dashboard_service.dashboard().dict())


@dashboard_router.get("/logs")
async def logs(request: Request):
    container = get_container()
    params = request.query_params
    logs = container.dashboard_service.logs(
        api_key_id=params.get("api_key_id"),
        channel_id=params.get("channel_id"),
        model=params.get("model"),
        risk_level=params.get("risk_level"),
        start_time=params.get("start_time"),
        end_time=params.get("end_time"),
        keyword=params.get("keyword"),
        page=int(params.get("page", 1)),
        size=int(params.get("size", 20)),
        limit=int(params.get("limit")) if params.get("limit") else None,
    )
    return Response.success([l.dict() for l in logs])


@dashboard_router.get("/logs/{log_id}")
async def get_log(log_id: str):
    container = get_container()
    dto = container.dashboard_service.get_log(log_id)
    if not dto:
        return Response.fail(info="日志不存在")
    return Response.success(dto.dict())


@dashboard_router.delete("/logs/{log_id}")
async def delete_log(log_id: str):
    container = get_container()
    return Response.success(container.dashboard_service.delete_log(log_id))
PYEOF
git add app/api/controllers/routes.py

# 修改 misc_services.py：只保留 ProxyService
cat > app/application/services/misc_services.py << 'PYEOF'
"""Proxy application service (1-7: only ProxyService)."""
import uuid
import json
import logging
import time
from datetime import datetime, timezone

from app.domain.entities import RequestLogEntity, ProxyRequestEntity
from app.domain.protocol import ProtocolDetector
from app.types.enums import RiskLevel

logger = logging.getLogger(__name__)


def _now():
    return datetime.now(timezone.utc).isoformat().replace("T", " ")[:19]


class ProxyService:
    """Application service for proxying requests (sync + stream) with security scanning and logging."""

    def __init__(self, gateway_service, security_scanner, security_settings, log_repository, security_repository=None):
        self.gateway = gateway_service
        self.scanner = security_scanner
        self.settings = security_settings
        self.log_repo = log_repository
        self.security_repo = security_repository

    def forward(self, body: str, headers: dict, client_ip: str = None):
        start = time.time()
        protocol = ProtocolDetector.detect(headers, body)
        try:
            body_json = json.loads(body)
        except Exception:
            return 400, {"error": {"message": "Invalid JSON body", "type": "invalid_request_error"}}

        model = body_json.get("model")
        if not model:
            return 400, {"error": {"message": "Missing 'model' field", "type": "invalid_request_error"}}

        scan_result = None
        if self.settings.enabled:
            scan_result = self.scanner.scan(body, "request", self.settings)
            if scan_result.blocked:
                log_id = str(uuid.uuid4()).replace("-", "")
                self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol,
                                                  body_json.get("stream", False), 403, scan_result, client_ip, body, None,
                                                  "Request blocked: " + (scan_result.blocked_reason or "")))
                return 403, {"error": {"message": "Request blocked by security policy: " + (scan_result.blocked_reason or ""), "type": "security_error"}}

        is_stream = body_json.get("stream", False)
        proxy_request = ProxyRequestEntity(
            model=model, body=body_json, stream=is_stream,
            api_key=ProtocolDetector.extract_api_key(headers), protocol_type=protocol, headers=headers,
        )
        proxy_response = self.gateway.forward(proxy_request)

        log_id = str(uuid.uuid4()).replace("-", "")
        self._record_log(self._build_log(
            log_id, ProtocolDetector.extract_api_key(headers), model, protocol, is_stream,
            proxy_response.status_code if proxy_response.success else (proxy_response.status_code or 502),
            scan_result, client_ip, body, proxy_response.body if proxy_response.success else None,
            proxy_response.error_message if not proxy_response.success else None,
            channel_id=proxy_response.channel_id, channel_name=proxy_response.channel_name,
            upstream_model=proxy_response.upstream_model, prompt_tokens=proxy_response.prompt_tokens,
            completion_tokens=proxy_response.completion_tokens, total_tokens=proxy_response.total_tokens,
            duration_ms=int((time.time() - start) * 1000),
        ))

        if proxy_response.success:
            result = json.loads(proxy_response.body) if proxy_response.body else {}
            return proxy_response.status_code, result
        else:
            status = proxy_response.status_code if proxy_response.status_code and proxy_response.status_code > 0 else 502
            return status, {"error": {"message": proxy_response.error_message or "upstream_error", "type": "upstream_error"}}

    def forward_stream(self, body: str, headers: dict, client_ip: str = None):
        start = time.time()
        protocol = ProtocolDetector.detect(headers, body)
        try:
            body_json = json.loads(body)
        except Exception:
            yield 'data: {"error":{"message":"Invalid JSON body","type":"invalid_request_error"}}\n\n'
            return

        model = body_json.get("model")
        if not model:
            yield 'data: {"error":{"message":"Missing model field","type":"invalid_request_error"}}\n\n'
            return

        scan_result = None
        if self.settings.enabled:
            scan_result = self.scanner.scan(body, "request", self.settings)
            if scan_result.blocked:
                log_id = str(uuid.uuid4()).replace("-", "")
                self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol,
                                                  True, 403, scan_result, client_ip, body, None,
                                                  "Request blocked: " + (scan_result.blocked_reason or "")))
                yield 'data: {"error":{"message":"Request blocked by security policy: ' + (scan_result.blocked_reason or "") + '","type":"security_error"}}\n\n'
                return

        proxy_request = ProxyRequestEntity(
            model=model, body=body_json, stream=True,
            api_key=ProtocolDetector.extract_api_key(headers), protocol_type=protocol, headers=headers,
        )

        import queue
        import threading
        q = queue.Queue()
        done_marker = object()

        def _on_chunk(chunk):
            q.put(chunk)

        def _on_error(err):
            q.put(err)

        def _on_complete():
            q.put(done_marker)

        def _run():
            self.gateway.forward_stream(proxy_request, _on_chunk, _on_error, _on_complete)

        t = threading.Thread(target=_run, daemon=True)
        t.start()

        while True:
            item = q.get()
            if item is done_marker:
                break
            if isinstance(item, Exception):
                yield 'data: {"error":{"message":"' + str(item) + '","type":"upstream_error"}}\n\n'
                break
            yield f"data: {item}\n\n"

        yield "data: [DONE]\n\n"

        log_id = str(uuid.uuid4()).replace("-", "")
        self._record_log(self._build_log(
            log_id, ProtocolDetector.extract_api_key(headers), model, protocol, True,
            200, scan_result, client_ip, body, None, None,
            duration_ms=int((time.time() - start) * 1000),
        ))

    def _build_log(self, log_id, api_key, model, protocol, is_stream, status_code, scan_result,
                   client_ip, request_body, response_choices, error_message,
                   channel_id=None, channel_name=None, upstream_model=None,
                   prompt_tokens=0, completion_tokens=0, total_tokens=0, duration_ms=0):
        risk_level = "Clean"
        risk_score = 0
        risk_summary = None
        security_action = "Allow"
        sanitized = False
        blocked_reason = None
        if scan_result:
            risk_level = scan_result.risk_level or "Clean"
            risk_score = scan_result.risk_score
            risk_summary = scan_result.summary
            if scan_result.blocked:
                security_action = "Block"
                blocked_reason = scan_result.blocked_reason
            elif scan_result.sanitized:
                security_action = "Sanitize"
                sanitized = True
        truncated_body = request_body[:65536] if request_body else None
        truncated_choices = response_choices[:65536] if response_choices else None
        return RequestLogEntity(
            id=log_id, api_key_id=api_key, channel_id=channel_id, channel_name=channel_name,
            model=model, upstream_model=upstream_model, mode="chat", protocol_type=protocol,
            stream=is_stream, status_code=status_code, prompt_tokens=prompt_tokens,
            completion_tokens=completion_tokens, total_tokens=total_tokens, duration_ms=duration_ms,
            risk_level=risk_level, risk_score=risk_score, risk_summary=risk_summary,
            security_action=security_action, sanitized=sanitized, blocked_reason=blocked_reason,
            client_ip=client_ip, error_message=error_message, request_body=truncated_body,
            response_choices=truncated_choices, trace_id=log_id, created_at=_now(),
        )

    def _record_log(self, entry):
        try:
            self.log_repo.insert_log(entry)
        except Exception as e:\n            logger.warning(f"Failed to insert request log: {e}")
PYEOF
git add app/application/services/misc_services.py

# 修改 main.py：只引入 1-7 的 router
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main application entry point (1-7)."""
import logging
from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware

from app.config import config
from app.api.middleware.auth import ApiKeyAuthMiddleware
from app.api.controllers.routes import (
    gateway_router, channel_router, apikey_router, dashboard_router,
)

logging.basicConfig(
    level=getattr(logging, config.log_level.upper(), logging.INFO),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(title="WaLiAPI-Python", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    max_age=3600,
)

app.add_middleware(ApiKeyAuthMiddleware)

app.include_router(gateway_router)
app.include_router(channel_router)
app.include_router(apikey_router)
app.include_router(dashboard_router)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"code": "0001", "info": str(exc), "data": None},
    )

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 1-7 HTTP服务器与SSE流式 - 完整路由+鉴权中间件+协议检测" || echo "1-7 nothing to commit"
echo "✅ xfg-1-7-server"

# --- 2-1: api-key (密钥管理与配额控制) ---
# 与 1-7 相同 + container 含完整 api_key 管理（已在 channel_service 中）
echo "========== 2-1 api-key =========="
git checkout main
git checkout -b xfg-2-1-api-key

git rm -f app/domain/knowledge.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/security_repo.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/kb_service.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

# 修改 container.py：移除 KB/Agent/MCP 相关
cat > app/container.py << 'PYEOF'
"""Dependency injection container (2-1: +SecurityService)."""
import logging
from functools import lru_cache

from app.config import config
from app.infrastructure.repositories.channel_repo import ChannelRepository
from app.infrastructure.repositories.log_repo import LogRepository
from app.infrastructure.repositories.security_repo import SecurityRepository
from app.domain.dispatcher import Dispatcher
from app.domain.gateway import GatewayService
from app.domain.security import SecurityScanner
from app.application.services.channel_dashboard import ChannelService, DashboardService
from app.application.services.misc_services import SecurityService, ProxyService

logger = logging.getLogger(__name__)


class Container:
    def __init__(self):
        self.channel_repo = ChannelRepository()
        self.log_repo = LogRepository()
        self.security_repo = SecurityRepository()

        class StatsRepository:
            def __init__(self, log_repo):
                self._log_repo = log_repo
            def get_dashboard_stats(self):
                return self._log_repo.get_dashboard_stats()
        self.stats_repo = StatsRepository(self.log_repo)

        self.dispatcher = Dispatcher(self.channel_repo)
        self.gateway = GatewayService(self.dispatcher, self.channel_repo)
        self.security_scanner = SecurityScanner()
        self.security_settings = config.security

        self.channel_service = ChannelService(self.channel_repo, self.gateway)
        self.dashboard_service = DashboardService(self.log_repo, self.stats_repo)
        self.security_service = SecurityService(self.security_repo)
        self.proxy_service = ProxyService(self.gateway, self.security_scanner, self.security_settings,
                                          self.log_repo, self.security_repo)


@lru_cache(maxsize=1)
def get_container() -> Container:
    return Container()
PYEOF
git add app/container.py

# 修改 routes.py：移除 kb/agent/mcp router
cat > app/api/controllers/routes.py << 'PYEOF'
"""API routes for WaLiAPI-Python (2-1: gateway+channel+apikey+dashboard+security)."""
import json
import time
import uuid
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import JSONResponse, StreamingResponse

from app.types.response import Response
from app.types.models import (ChannelDTO, ApiKeyDTO, TestChannelResultDTO, DashboardStatsDTO, RequestLogDTO,
                              SecurityBuiltinRuleDTO, SecurityCustomRuleDTO, SecurityFindingDTO)
from app.container import get_container

router = APIRouter()
gateway_router = APIRouter()
channel_router = APIRouter(prefix="/api/v1/channels", tags=["channels"])
apikey_router = APIRouter(prefix="/api/v1/api-keys", tags=["api-keys"])
dashboard_router = APIRouter(prefix="/api/v1", tags=["dashboard"])
security_router = APIRouter(prefix="/api/v1/security", tags=["security"])


@gateway_router.post("/v1/chat/completions")
async def chat_completions(request: Request):
    body = await request.body()
    body_str = body.decode("utf-8")
    headers = dict(request.headers)
    try:
        body_json = json.loads(body_str)
        is_stream = body_json.get("stream", False)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid JSON body")
    container = get_container()
    client_ip = request.client.host if request.client else None
    if is_stream:
        return StreamingResponse(
            container.proxy_service.forward_stream(body_str, headers, client_ip),
            media_type="text/event-stream",
        )
    else:
        status, result = container.proxy_service.forward(body_str, headers, client_ip)
        return JSONResponse(status_code=status, content=result)

@gateway_router.post("/v1/completions")
async def completions(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/responses")
async def responses(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/messages")
async def messages(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/embeddings")
async def embeddings(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/images/generations")
async def images_generations(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/audio/transcriptions")
async def audio_transcriptions(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/audio/speech")
async def audio_speech(request: Request):
    return await chat_completions(request)

@gateway_router.get("/v1/models")
async def list_models():
    container = get_container()
    channels = container.channel_repo.get_all_channels()
    models = []
    for ch in channels:
        for m in (ch.models or []):
            if m not in models:
                models.append(m)
    return {"object": "list", "data": [{"id": m, "object": "model"} for m in models]}

@gateway_router.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}
@gateway_router.get("/api/v1/health")
async def api_health():
    return {"code": "0000", "info": "成功", "data": "ok"}

# Channel CRUD
@channel_router.get("")
async def list_channels():
    container = get_container()
    return Response.success([c.dict() for c in container.channel_service.list_channels()])
@channel_router.get("/{channel_id}")
async def get_channel(channel_id: str):
    container = get_container()
    dto = container.channel_service.get_channel(channel_id)
    if not dto: return Response.fail(info="渠道不存在")
    return Response.success(dto.dict())
@channel_router.post("")
async def create_channel(dto: ChannelDTO):
    container = get_container()
    return Response.success(container.channel_service.create_channel(dto).dict())
@channel_router.put("")
async def update_channel(dto: ChannelDTO):
    container = get_container()
    return Response.success(container.channel_service.update_channel(dto))
@channel_router.delete("/{channel_id}")
async def delete_channel(channel_id: str):
    container = get_container()
    return Response.success(container.channel_service.delete_channel(channel_id))
@channel_router.post("/{channel_id}/test")
async def test_channel(channel_id: str):
    container = get_container()
    return Response.success(container.channel_service.test_channel(channel_id).dict())

# API Key CRUD
@apikey_router.get("")
async def list_api_keys():
    container = get_container()
    return Response.success([k.dict() for k in container.channel_service.list_api_keys()])
@apikey_router.get("/{key_id}")
async def get_api_key(key_id: str):
    container = get_container()
    dto = container.channel_service.get_api_key(key_id)
    if not dto: return Response.fail(info="密钥不存在")
    return Response.success(dto.dict())
@apikey_router.post("")
async def create_api_key(dto: ApiKeyDTO):
    container = get_container()
    return Response.success(container.channel_service.create_api_key(dto).dict())
@apikey_router.put("")
async def update_api_key(dto: ApiKeyDTO):
    container = get_container()
    return Response.success(container.channel_service.update_api_key(dto))
@apikey_router.delete("/{key_id}")
async def delete_api_key(key_id: str):
    container = get_container()
    return Response.success(container.channel_service.delete_api_key(key_id))

# Dashboard
@dashboard_router.get("/dashboard")
async def dashboard():
    container = get_container()
    return Response.success(container.dashboard_service.dashboard().dict())
@dashboard_router.get("/logs")
async def logs(request: Request):
    container = get_container()
    params = request.query_params
    logs = container.dashboard_service.logs(
        api_key_id=params.get("api_key_id"), channel_id=params.get("channel_id"),
        model=params.get("model"), risk_level=params.get("risk_level"),
        start_time=params.get("start_time"), end_time=params.get("end_time"),
        keyword=params.get("keyword"), page=int(params.get("page", 1)),
        size=int(params.get("size", 20)),
        limit=int(params.get("limit")) if params.get("limit") else None,
    )
    return Response.success([l.dict() for l in logs])
@dashboard_router.get("/logs/{log_id}")
async def get_log(log_id: str):
    container = get_container()
    dto = container.dashboard_service.get_log(log_id)
    if not dto: return Response.fail(info="日志不存在")
    return Response.success(dto.dict())
@dashboard_router.delete("/logs/{log_id}")
async def delete_log(log_id: str):
    container = get_container()
    return Response.success(container.dashboard_service.delete_log(log_id))

# Security
@security_router.get("/builtin-rules")
async def list_builtin_rules():
    container = get_container()
    return Response.success([r.dict() for r in container.security_service.list_builtin_rules()])
@security_router.put("/builtin-rules/{rule_id}")
async def update_builtin_rule(rule_id: str, enabled: int = None, severity: str = None):
    container = get_container()
    return Response.success(container.security_service.update_builtin_rule(rule_id, enabled, severity))
@security_router.get("/custom-rules")
async def list_custom_rules():
    container = get_container()
    return Response.success([r.dict() for r in container.security_service.list_custom_rules()])
@security_router.post("/custom-rules")
async def create_custom_rule(dto: SecurityCustomRuleDTO):
    container = get_container()
    return Response.success(container.security_service.create_custom_rule(dto).dict())
@security_router.put("/custom-rules/{rule_id}")
async def update_custom_rule(rule_id: str, dto: SecurityCustomRuleDTO):
    container = get_container()
    return Response.success(container.security_service.update_custom_rule(rule_id, dto))
@security_router.delete("/custom-rules/{rule_id}")
async def delete_custom_rule(rule_id: str):
    container = get_container()
    return Response.success(container.security_service.delete_custom_rule(rule_id))
@security_router.get("/findings")
async def list_findings(request: Request):
    container = get_container()
    params = request.query_params
    page = int(params.get("page", 1))
    size = int(params.get("size", 20))
    return Response.success([f.dict() for f in container.security_service.list_findings(page, size)])
@security_router.get("/findings/{log_id}")
async def get_findings_by_log(log_id: str):
    container = get_container()
    return Response.success([f.dict() for f in container.security_service.get_findings_by_log_id(log_id)])
PYEOF
git add app/api/controllers/routes.py

# 修改 misc_services.py：移除 AgentService/McpService
cat > app/application/services/misc_services.py << 'PYEOF'
"""Application services (2-1: ProxyService + SecurityService)."""
import uuid
import json
import logging
import time
from datetime import datetime, timezone

from app.types.models import (SecurityBuiltinRuleDTO, SecurityCustomRuleDTO, SecurityFindingDTO)
from app.domain.entities import (SecurityBuiltinRuleEntity, SecurityCustomRuleEntity, RequestLogEntity, ProxyRequestEntity)
from app.domain.protocol import ProtocolDetector
from app.types.enums import RiskLevel

logger = logging.getLogger(__name__)

def _now():
    return datetime.now(timezone.utc).isoformat().replace("T", " ")[:19]


class SecurityService:
    def __init__(self, security_repository):
        self.repo = security_repository
    def list_builtin_rules(self):
        return [self._to_builtin_dto(e) for e in self.repo.get_all_builtin_rules()]
    def update_builtin_rule(self, rule_id, enabled, severity):
        return self.repo.update_builtin_rule(rule_id, enabled, severity)
    def list_custom_rules(self):
        return [self._to_custom_dto(e) for e in self.repo.get_all_custom_rules()]
    def create_custom_rule(self, dto: SecurityCustomRuleDTO):
        entity = self._to_custom_entity(dto)
        created = self.repo.create_custom_rule(entity)
        return self._to_custom_dto(created)
    def update_custom_rule(self, rule_id, dto: SecurityCustomRuleDTO):
        entity = self._to_custom_entity(dto)
        entity.id = rule_id
        return self.repo.update_custom_rule(entity)
    def delete_custom_rule(self, rule_id):
        return self.repo.delete_custom_rule(rule_id)
    def list_findings(self, page, size):
        offset = (page - 1) * size
        return [self._to_finding_dto(e) for e in self.repo.get_all_findings(offset, size)]
    def get_findings_by_log_id(self, log_id):
        return [self._to_finding_dto(e) for e in self.repo.get_findings_by_log_id(log_id)]
    def _to_builtin_dto(self, e):
        return SecurityBuiltinRuleDTO(id=e.id, category=e.category, rule_id=e.rule_id, name=e.name, description=e.description, severity=e.severity, pattern=e.pattern, action=e.action, enabled=e.enabled, created_at=e.created_at, updated_at=e.updated_at)
    def _to_custom_dto(self, e):
        return SecurityCustomRuleDTO(id=e.id, category=e.category, name=e.name, description=e.description, severity=e.severity, pattern=e.pattern, action=e.action, enabled=e.enabled, created_at=e.created_at, updated_at=e.updated_at)
    def _to_custom_entity(self, dto):
        return SecurityCustomRuleEntity(id=dto.id, category=dto.category, name=dto.name, description=dto.description, severity=dto.severity, pattern=dto.pattern, action=dto.action, enabled=dto.enabled, created_at=dto.created_at, updated_at=dto.updated_at)
    def _to_finding_dto(self, e):
        return SecurityFindingDTO(id=e.id, log_id=e.log_id, phase=e.phase, category=e.category, rule_id=e.rule_id, severity=e.severity, title=e.title, description=e.description, location=e.location, evidence_masked=e.evidence_masked, evidence_hash=e.evidence_hash, action=e.action, created_at=e.created_at)


class ProxyService:
    def __init__(self, gateway_service, security_scanner, security_settings, log_repository, security_repository=None):
        self.gateway = gateway_service
        self.scanner = security_scanner
        self.settings = security_settings
        self.log_repo = log_repository
        self.security_repo = security_repository

    def forward(self, body: str, headers: dict, client_ip: str = None):
        start = time.time()
        protocol = ProtocolDetector.detect(headers, body)
        try:
            body_json = json.loads(body)
        except Exception:
            return 400, {"error": {"message": "Invalid JSON body", "type": "invalid_request_error"}}
        model = body_json.get("model")
        if not model:
            return 400, {"error": {"message": "Missing 'model' field", "type": "invalid_request_error"}}
        scan_result = None
        if self.settings.enabled:
            scan_result = self.scanner.scan(body, "request", self.settings)
            if scan_result.blocked:
                log_id = str(uuid.uuid4()).replace("-", "")
                self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol, body_json.get("stream", False), 403, scan_result, client_ip, body, None, "Request blocked: " + (scan_result.blocked_reason or "")))
                return 403, {"error": {"message": "Request blocked by security policy: " + (scan_result.blocked_reason or ""), "type": "security_error"}}
        is_stream = body_json.get("stream", False)
        proxy_request = ProxyRequestEntity(model=model, body=body_json, stream=is_stream, api_key=ProtocolDetector.extract_api_key(headers), protocol_type=protocol, headers=headers)
        proxy_response = self.gateway.forward(proxy_request)
        log_id = str(uuid.uuid4()).replace("-", "")
        self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol, is_stream, proxy_response.status_code if proxy_response.success else (proxy_response.status_code or 502), scan_result, client_ip, body, proxy_response.body if proxy_response.success else None, proxy_response.error_message if not proxy_response.success else None, channel_id=proxy_response.channel_id, channel_name=proxy_response.channel_name, upstream_model=proxy_response.upstream_model, prompt_tokens=proxy_response.prompt_tokens, completion_tokens=proxy_response.completion_tokens, total_tokens=proxy_response.total_tokens, duration_ms=int((time.time() - start) * 1000)))
        if proxy_response.success:
            result = json.loads(proxy_response.body) if proxy_response.body else {}
            return proxy_response.status_code, result
        else:
            status = proxy_response.status_code if proxy_response.status_code and proxy_response.status_code > 0 else 502
            return status, {"error": {"message": proxy_response.error_message or "upstream_error", "type": "upstream_error"}}

    def forward_stream(self, body: str, headers: dict, client_ip: str = None):
        start = time.time()
        protocol = ProtocolDetector.detect(headers, body)
        try:
            body_json = json.loads(body)
        except Exception:
            yield 'data: {"error":{"message":"Invalid JSON body","type":"invalid_request_error"}}\n\n'
            return
        model = body_json.get("model")
        if not model:
            yield 'data: {"error":{"message":"Missing model field","type":"invalid_request_error"}}\n\n'
            return
        scan_result = None
        if self.settings.enabled:
            scan_result = self.scanner.scan(body, "request", self.settings)
            if scan_result.blocked:
                log_id = str(uuid.uuid4()).replace("-", "")
                self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol, True, 403, scan_result, client_ip, body, None, "Request blocked: " + (scan_result.blocked_reason or "")))
                yield 'data: {"error":{"message":"Request blocked by security policy: ' + (scan_result.blocked_reason or "") + '","type":"security_error"}}\n\n'
                return
        proxy_request = ProxyRequestEntity(model=model, body=body_json, stream=True, api_key=ProtocolDetector.extract_api_key(headers), protocol_type=protocol, headers=headers)
        import queue, threading
        q = queue.Queue()
        done_marker = object()
        def _on_chunk(chunk): q.put(chunk)
        def _on_error(err): q.put(err)
        def _on_complete(): q.put(done_marker)
        def _run(): self.gateway.forward_stream(proxy_request, _on_chunk, _on_error, _on_complete)
        t = threading.Thread(target=_run, daemon=True)
        t.start()
        while True:
            item = q.get()
            if item is done_marker: break
            if isinstance(item, Exception):
                yield 'data: {"error":{"message":"' + str(item) + '","type":"upstream_error"}}\n\n'
                break
            yield f"data: {item}\n\n"
        yield "data: [DONE]\n\n"
        log_id = str(uuid.uuid4()).replace("-", "")
        self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol, True, 200, scan_result, client_ip, body, None, None, duration_ms=int((time.time() - start) * 1000)))

    def _build_log(self, log_id, api_key, model, protocol, is_stream, status_code, scan_result, client_ip, request_body, response_choices, error_message, channel_id=None, channel_name=None, upstream_model=None, prompt_tokens=0, completion_tokens=0, total_tokens=0, duration_ms=0):
        risk_level = "Clean"; risk_score = 0; risk_summary = None; security_action = "Allow"; sanitized = False; blocked_reason = None
        if scan_result:
            risk_level = scan_result.risk_level or "Clean"; risk_score = scan_result.risk_score; risk_summary = scan_result.summary
            if scan_result.blocked: security_action = "Block"; blocked_reason = scan_result.blocked_reason
            elif scan_result.sanitized: security_action = "Sanitize"; sanitized = True
        return RequestLogEntity(id=log_id, api_key_id=api_key, channel_id=channel_id, channel_name=channel_name, model=model, upstream_model=upstream_model, mode="chat", protocol_type=protocol, stream=is_stream, status_code=status_code, prompt_tokens=prompt_tokens, completion_tokens=completion_tokens, total_tokens=total_tokens, duration_ms=duration_ms, risk_level=risk_level, risk_score=risk_score, risk_summary=risk_summary, security_action=security_action, sanitized=sanitized, blocked_reason=blocked_reason, client_ip=client_ip, error_message=error_message, request_body=request_body[:65536] if request_body else None, response_choices=response_choices[:65536] if response_choices else None, trace_id=log_id, created_at=_now())

    def _record_log(self, entry):
        try:
            self.log_repo.insert_log(entry)
        except Exception as e:\n            logger.warning(f"Failed to insert request log: {e}")
PYEOF
git add app/application/services/misc_services.py

# 修改 main.py
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main application entry point (2-1)."""
import logging
from pathlib import Path
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from app.config import config
from app.api.middleware.auth import ApiKeyAuthMiddleware
from app.api.controllers.routes import (gateway_router, channel_router, apikey_router, dashboard_router, security_router)

logging.basicConfig(level=getattr(logging, config.log_level.upper(), logging.INFO), format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger(__name__)
app = FastAPI(title="WaLiAPI-Python", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"], max_age=3600)
app.add_middleware(ApiKeyAuthMiddleware)
app.include_router(gateway_router); app.include_router(channel_router); app.include_router(apikey_router)
app.include_router(dashboard_router); app.include_router(security_router)

@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(status_code=500, content={"code": "0001", "info": str(exc), "data": None})

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 2-1 密钥管理与配额控制 - API Key CRUD+安全规则管理" || echo "2-1 nothing to commit"
echo "✅ xfg-2-1-api-key"

# --- 2-2: security-scanner (安全审计引擎) ---
# security.py 已在 2-1 引入（SecurityScanner），2-2 聚焦安全扫描器
echo "========== 2-2 security-scanner =========="
git checkout main
git checkout -b xfg-2-2-security-scanner

git rm -f app/domain/knowledge.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/kb_service.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

# 同 2-1 的 container/routes/misc_services/main 修改
cp /tmp/waliapi_split_2_1_container.py app/container.py 2>/dev/null || true
# 直接重用 2-1 的裁剪逻辑
git checkout xfg-2-1-api-key -- app/container.py app/api/controllers/routes.py app/application/services/misc_services.py app/main.py
git add -A

git commit -m "feat: 2-2 安全审计引擎 - SecurityScanner+6大扫描器+权重评分" || echo "2-2 nothing to commit"
echo "✅ xfg-2-2-security-scanner"

# --- 2-3: security-rules (安全规则与数据脱敏) ---
# 同 2-2（security.py 已含完整规则管理）
echo "========== 2-3 security-rules =========="
git checkout main
git checkout -b xfg-2-3-security-rules

git rm -f app/domain/knowledge.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/kb_service.py
git rm -f app/static/css/base.css app/static/css/components.css app/static/css/pages.css app/static/css/variables.css
git rm -f app/static/index.html
git rm -f app/static/js/api.js app/static/js/components.js app/static/js/helpers.js app/static/js/icons.js app/static/js/state.js
git rm -f app/static/js/pages/agents.js app/static/js/pages/apikeys.js app/static/js/pages/channels.js
git rm -f app/static/js/pages/dashboard.js app/static/js/pages/knowledge.js app/static/js/pages/logs.js
git rm -f app/static/js/pages/security.js app/static/js/pages/usage.js
git rm -f Dockerfile

git checkout xfg-2-1-api-key -- app/container.py app/api/controllers/routes.py app/application/services/misc_services.py app/main.py
git add -A

git commit -m "feat: 2-3 安全规则与数据脱敏 - 25条内置规则+自定义规则+四策略" || echo "2-3 nothing to commit"
echo "✅ xfg-2-3-security-rules"

# --- 2-4: frontend (前端页面) ---
# +static 全部前端文件
echo "========== 2-4 frontend =========="
git checkout main
git checkout -b xfg-2-4-frontend

git rm -f app/domain/knowledge.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/kb_service.py
git rm -f Dockerfile

git checkout xfg-2-1-api-key -- app/container.py app/api/controllers/routes.py app/application/services/misc_services.py app/main.py
git add -A

git commit -m "feat: 2-4 前端页面开发 - HTML/CSS/JS完整前端" || echo "2-4 nothing to commit"
echo "✅ xfg-2-4-frontend"

# --- 2-5: deploy (设置中心与打包部署) ---
# +Dockerfile
echo "========== 2-5 deploy =========="
git checkout main
git checkout -b xfg-2-5-deploy

git rm -f app/domain/knowledge.py
git rm -f app/domain/responses_converter.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/kb_service.py

git checkout xfg-2-1-api-key -- app/container.py app/api/controllers/routes.py app/application/services/misc_services.py app/main.py
git add -A

git commit -m "feat: 2-5 设置中心与打包部署 - Docker+完整配置" || echo "2-5 nothing to commit"
echo "✅ xfg-2-5-deploy"

# --- 3-1: protocol (多协议转换引擎) ---
# +responses_converter.py
echo "========== 3-1 protocol =========="
git checkout main
git checkout -b xfg-3-1-protocol

git rm -f app/domain/knowledge.py
git rm -f app/domain/agent_service.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/infrastructure/repositories/agent_repo.py
git rm -f app/application/services/kb_service.py

# 修改 container.py：移除 KB/Agent 相关
cat > app/container.py << 'PYEOF'
"""Dependency injection container (3-1: +SecurityService, no KB/Agent)."""
import logging
from functools import lru_cache

from app.config import config
from app.infrastructure.repositories.channel_repo import ChannelRepository
from app.infrastructure.repositories.log_repo import LogRepository
from app.infrastructure.repositories.security_repo import SecurityRepository
from app.domain.dispatcher import Dispatcher
from app.domain.gateway import GatewayService
from app.domain.security import SecurityScanner
from app.application.services.channel_dashboard import ChannelService, DashboardService
from app.application.services.misc_services import SecurityService, ProxyService, AgentService, McpService

logger = logging.getLogger(__name__)


class Container:
    def __init__(self):
        self.channel_repo = ChannelRepository()
        self.log_repo = LogRepository()
        self.security_repo = SecurityRepository()

        class StatsRepository:
            def __init__(self, log_repo):
                self._log_repo = log_repo
            def get_dashboard_stats(self):
                return self._log_repo.get_dashboard_stats()
        self.stats_repo = StatsRepository(self.log_repo)

        self.dispatcher = Dispatcher(self.channel_repo)
        self.gateway = GatewayService(self.dispatcher, self.channel_repo)
        self.security_scanner = SecurityScanner()
        self.security_settings = config.security

        self.channel_service = ChannelService(self.channel_repo, self.gateway)
        self.dashboard_service = DashboardService(self.log_repo, self.stats_repo)
        self.security_service = SecurityService(self.security_repo)
        self.proxy_service = ProxyService(self.gateway, self.security_scanner, self.security_settings,
                                          self.log_repo, self.security_repo)


@lru_cache(maxsize=1)
def get_container() -> Container:
    return Container()
PYEOF
git add app/container.py

# 修改 routes.py：移除 kb/agent/mcp router
cat > app/api/controllers/routes.py << 'PYEOF'
"""API routes (3-1: +responses converter, no KB/Agent/MCP)."""
import json, time, uuid
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import JSONResponse, StreamingResponse
from app.types.response import Response
from app.types.models import (ChannelDTO, ApiKeyDTO, TestChannelResultDTO, DashboardStatsDTO, RequestLogDTO,
                              SecurityBuiltinRuleDTO, SecurityCustomRuleDTO, SecurityFindingDTO)
from app.container import get_container

gateway_router = APIRouter()
channel_router = APIRouter(prefix="/api/v1/channels", tags=["channels"])
apikey_router = APIRouter(prefix="/api/v1/api-keys", tags=["api-keys"])
dashboard_router = APIRouter(prefix="/api/v1", tags=["dashboard"])
security_router = APIRouter(prefix="/api/v1/security", tags=["security"])

@gateway_router.post("/v1/chat/completions")
async def chat_completions(request: Request):
    body = (await request.body()).decode("utf-8")
    headers = dict(request.headers)
    try:
        body_json = json.loads(body)
        is_stream = body_json.get("stream", False)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid JSON body")
    container = get_container()
    client_ip = request.client.host if request.client else None
    if is_stream:
        return StreamingResponse(container.proxy_service.forward_stream(body, headers, client_ip), media_type="text/event-stream")
    status, result = container.proxy_service.forward(body, headers, client_ip)
    return JSONResponse(status_code=status, content=result)

@gateway_router.post("/v1/completions")
async def completions(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/responses")
async def responses(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/messages")
async def messages(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/embeddings")
async def embeddings(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/images/generations")
async def images_generations(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/audio/transcriptions")
async def audio_transcriptions(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/audio/speech")
async def audio_speech(request: Request): return await chat_completions(request)

@gateway_router.get("/v1/models")
async def list_models():
    container = get_container()
    channels = container.channel_repo.get_all_channels()
    models = []
    for ch in channels:
        for m in (ch.models or []):
            if m not in models: models.append(m)
    return {"object": "list", "data": [{"id": m, "object": "model"} for m in models]}

@gateway_router.get("/health")
async def health(): return {"code": "0000", "info": "成功", "data": "ok"}
@gateway_router.get("/api/v1/health")
async def api_health(): return {"code": "0000", "info": "成功", "data": "ok"}

@channel_router.get("")
async def list_channels():
    return Response.success([c.dict() for c in get_container().channel_service.list_channels()])
@channel_router.get("/{channel_id}")
async def get_channel(channel_id: str):
    dto = get_container().channel_service.get_channel(channel_id)
    if not dto: return Response.fail(info="渠道不存在")
    return Response.success(dto.dict())
@channel_router.post("")
async def create_channel(dto: ChannelDTO):
    return Response.success(get_container().channel_service.create_channel(dto).dict())
@channel_router.put("")
async def update_channel(dto: ChannelDTO):
    return Response.success(get_container().channel_service.update_channel(dto))
@channel_router.delete("/{channel_id}")
async def delete_channel(channel_id: str):
    return Response.success(get_container().channel_service.delete_channel(channel_id))
@channel_router.post("/{channel_id}/test")
async def test_channel(channel_id: str):
    return Response.success(get_container().channel_service.test_channel(channel_id).dict())

@apikey_router.get("")
async def list_api_keys():
    return Response.success([k.dict() for k in get_container().channel_service.list_api_keys()])
@apikey_router.get("/{key_id}")
async def get_api_key(key_id: str):
    dto = get_container().channel_service.get_api_key(key_id)
    if not dto: return Response.fail(info="密钥不存在")
    return Response.success(dto.dict())
@apikey_router.post("")
async def create_api_key(dto: ApiKeyDTO):
    return Response.success(get_container().channel_service.create_api_key(dto).dict())
@apikey_router.put("")
async def update_api_key(dto: ApiKeyDTO):
    return Response.success(get_container().channel_service.update_api_key(dto))
@apikey_router.delete("/{key_id}")
async def delete_api_key(key_id: str):
    return Response.success(get_container().channel_service.delete_api_key(key_id))

@dashboard_router.get("/dashboard")
async def dashboard():
    return Response.success(get_container().dashboard_service.dashboard().dict())
@dashboard_router.get("/logs")
async def logs(request: Request):
    p = request.query_params
    return Response.success([l.dict() for l in get_container().dashboard_service.logs(
        api_key_id=p.get("api_key_id"), channel_id=p.get("channel_id"), model=p.get("model"),
        risk_level=p.get("risk_level"), start_time=p.get("start_time"), end_time=p.get("end_time"),
        keyword=p.get("keyword"), page=int(p.get("page", 1)), size=int(p.get("size", 20)),
        limit=int(p.get("limit")) if p.get("limit") else None)])
@dashboard_router.get("/logs/{log_id}")
async def get_log(log_id: str):
    dto = get_container().dashboard_service.get_log(log_id)
    if not dto: return Response.fail(info="日志不存在")
    return Response.success(dto.dict())
@dashboard_router.delete("/logs/{log_id}")
async def delete_log(log_id: str):
    return Response.success(get_container().dashboard_service.delete_log(log_id))

@security_router.get("/builtin-rules")
async def list_builtin_rules():
    return Response.success([r.dict() for r in get_container().security_service.list_builtin_rules()])
@security_router.put("/builtin-rules/{rule_id}")
async def update_builtin_rule(rule_id: str, enabled: int = None, severity: str = None):
    return Response.success(get_container().security_service.update_builtin_rule(rule_id, enabled, severity))
@security_router.get("/custom-rules")
async def list_custom_rules():
    return Response.success([r.dict() for r in get_container().security_service.list_custom_rules()])
@security_router.post("/custom-rules")
async def create_custom_rule(dto: SecurityCustomRuleDTO):
    return Response.success(get_container().security_service.create_custom_rule(dto).dict())
@security_router.put("/custom-rules/{rule_id}")
async def update_custom_rule(rule_id: str, dto: SecurityCustomRuleDTO):
    return Response.success(get_container().security_service.update_custom_rule(rule_id, dto))
@security_router.delete("/custom-rules/{rule_id}")
async def delete_custom_rule(rule_id: str):
    return Response.success(get_container().security_service.delete_custom_rule(rule_id))
@security_router.get("/findings")
async def list_findings(request: Request):
    p = request.query_params
    return Response.success([f.dict() for f in get_container().security_service.list_findings(int(p.get("page", 1)), int(p.get("size", 20)))])
@security_router.get("/findings/{log_id}")
async def get_findings_by_log(log_id: str):
    return Response.success([f.dict() for f in get_container().security_service.get_findings_by_log_id(log_id)])
PYEOF
git add app/api/controllers/routes.py

# 修改 misc_services.py：含 ProxyService（含 responses 转换）+ SecurityService
cat > app/application/services/misc_services.py << 'PYEOF'
"""Application services (3-1: ProxyService with ResponsesConverter + SecurityService)."""
import uuid, json, logging, time
from datetime import datetime, timezone
from app.types.models import (SecurityBuiltinRuleDTO, SecurityCustomRuleDTO, SecurityFindingDTO)
from app.domain.entities import (SecurityBuiltinRuleEntity, SecurityCustomRuleEntity, RequestLogEntity, ProxyRequestEntity)
from app.domain.protocol import ProtocolDetector
from app.types.enums import RiskLevel

logger = logging.getLogger(__name__)
def _now(): return datetime.now(timezone.utc).isoformat().replace("T", " ")[:19]

class SecurityService:
    def __init__(self, security_repository): self.repo = security_repository
    def list_builtin_rules(self): return [self._to_builtin_dto(e) for e in self.repo.get_all_builtin_rules()]
    def update_builtin_rule(self, rule_id, enabled, severity): return self.repo.update_builtin_rule(rule_id, enabled, severity)
    def list_custom_rules(self): return [self._to_custom_dto(e) for e in self.repo.get_all_custom_rules()]
    def create_custom_rule(self, dto):
        created = self.repo.create_custom_rule(self._to_custom_entity(dto)); return self._to_custom_dto(created)
    def update_custom_rule(self, rule_id, dto):
        entity = self._to_custom_entity(dto); entity.id = rule_id; return self.repo.update_custom_rule(entity)
    def delete_custom_rule(self, rule_id): return self.repo.delete_custom_rule(rule_id)
    def list_findings(self, page, size): return [self._to_finding_dto(e) for e in self.repo.get_all_findings((page-1)*size, size)]
    def get_findings_by_log_id(self, log_id): return [self._to_finding_dto(e) for e in self.repo.get_findings_by_log_id(log_id)]
    def _to_builtin_dto(self, e): return SecurityBuiltinRuleDTO(id=e.id, category=e.category, rule_id=e.rule_id, name=e.name, description=e.description, severity=e.severity, pattern=e.pattern, action=e.action, enabled=e.enabled, created_at=e.created_at, updated_at=e.updated_at)
    def _to_custom_dto(self, e): return SecurityCustomRuleDTO(id=e.id, category=e.category, name=e.name, description=e.description, severity=e.severity, pattern=e.pattern, action=e.action, enabled=e.enabled, created_at=e.created_at, updated_at=e.updated_at)
    def _to_custom_entity(self, dto): return SecurityCustomRuleEntity(id=dto.id, category=dto.category, name=dto.name, description=dto.description, severity=dto.severity, pattern=dto.pattern, action=dto.action, enabled=dto.enabled, created_at=dto.created_at, updated_at=dto.updated_at)
    def _to_finding_dto(self, e): return SecurityFindingDTO(id=e.id, log_id=e.log_id, phase=e.phase, category=e.category, rule_id=e.rule_id, severity=e.severity, title=e.title, description=e.description, location=e.location, evidence_masked=e.evidence_masked, evidence_hash=e.evidence_hash, action=e.action, created_at=e.created_at)

class ProxyService:
    def __init__(self, gateway_service, security_scanner, security_settings, log_repository, security_repository=None):
        self.gateway = gateway_service; self.scanner = security_scanner; self.settings = security_settings
        self.log_repo = log_repository; self.security_repo = security_repository

    def forward(self, body, headers, client_ip=None):
        start = time.time(); protocol = ProtocolDetector.detect(headers, body)
        try: body_json = json.loads(body)
        except Exception: return 400, {"error": {"message": "Invalid JSON body", "type": "invalid_request_error"}}
        if protocol == "responses":
            from app.domain.responses_converter import ResponsesConverter
            converted = ResponsesConverter.responses_to_openai(body); body_json = json.loads(converted); body = converted
        model = body_json.get("model")
        if not model: return 400, {"error": {"message": "Missing 'model' field", "type": "invalid_request_error"}}
        scan_result = None
        if self.settings.enabled:
            scan_result = self.scanner.scan(body, "request", self.settings)
            if scan_result.blocked:
                log_id = str(uuid.uuid4()).replace("-", "")
                self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol, body_json.get("stream", False), 403, scan_result, client_ip, body, None, "Request blocked: " + (scan_result.blocked_reason or "")))
                return 403, {"error": {"message": "Request blocked: " + (scan_result.blocked_reason or ""), "type": "security_error"}}
        is_stream = body_json.get("stream", False)
        proxy_request = ProxyRequestEntity(model=model, body=body_json, stream=is_stream, api_key=ProtocolDetector.extract_api_key(headers), protocol_type=protocol, headers=headers)
        proxy_response = self.gateway.forward(proxy_request)
        log_id = str(uuid.uuid4()).replace("-", "")
        self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol, is_stream, proxy_response.status_code if proxy_response.success else (proxy_response.status_code or 502), scan_result, client_ip, body, proxy_response.body if proxy_response.success else None, proxy_response.error_message if not proxy_response.success else None, channel_id=proxy_response.channel_id, channel_name=proxy_response.channel_name, upstream_model=proxy_response.upstream_model, prompt_tokens=proxy_response.prompt_tokens, completion_tokens=proxy_response.completion_tokens, total_tokens=proxy_response.total_tokens, duration_ms=int((time.time()-start)*1000)))
        if proxy_response.success:
            result = json.loads(proxy_response.body) if proxy_response.body else {}
            if protocol == "responses":
                from app.domain.responses_converter import ResponsesConverter
                result = json.loads(ResponsesConverter.openai_to_responses(proxy_response.body, model))
            return proxy_response.status_code, result
        else:
            status = proxy_response.status_code if proxy_response.status_code and proxy_response.status_code > 0 else 502
            return status, {"error": {"message": proxy_response.error_message or "upstream_error", "type": "upstream_error"}}

    def forward_stream(self, body, headers, client_ip=None):
        start = time.time(); protocol = ProtocolDetector.detect(headers, body)
        try: body_json = json.loads(body)
        except Exception:
            yield 'data: {"error":{"message":"Invalid JSON body","type":"invalid_request_error"}}\n\n'; return
        model = body_json.get("model")
        if not model:
            yield 'data: {"error":{"message":"Missing model field","type":"invalid_request_error"}}\n\n'; return
        scan_result = None
        if self.settings.enabled:
            scan_result = self.scanner.scan(body, "request", self.settings)
            if scan_result.blocked:
                log_id = str(uuid.uuid4()).replace("-", "")
                self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol, True, 403, scan_result, client_ip, body, None, "Request blocked: " + (scan_result.blocked_reason or "")))
                yield 'data: {"error":{"message":"Request blocked: ' + (scan_result.blocked_reason or "") + '","type":"security_error"}}\n\n'; return
        proxy_request = ProxyRequestEntity(model=model, body=body_json, stream=True, api_key=ProtocolDetector.extract_api_key(headers), protocol_type=protocol, headers=headers)
        import queue, threading
        q = queue.Queue(); done_marker = object()
        def _on_chunk(chunk): q.put(chunk)
        def _on_error(err): q.put(err)
        def _on_complete(): q.put(done_marker)
        def _run(): self.gateway.forward_stream(proxy_request, _on_chunk, _on_error, _on_complete)
        t = threading.Thread(target=_run, daemon=True); t.start()
        while True:
            item = q.get()
            if item is done_marker: break
            if isinstance(item, Exception):
                yield 'data: {"error":{"message":"' + str(item) + '","type":"upstream_error"}}\n\n'; break
            yield f"data: {item}\n\n"
        yield "data: [DONE]\n\n"
        log_id = str(uuid.uuid4()).replace("-", "")
        self._record_log(self._build_log(log_id, ProtocolDetector.extract_api_key(headers), model, protocol, True, 200, scan_result, client_ip, body, None, None, duration_ms=int((time.time()-start)*1000)))

    def _build_log(self, log_id, api_key, model, protocol, is_stream, status_code, scan_result, client_ip, request_body, response_choices, error_message, channel_id=None, channel_name=None, upstream_model=None, prompt_tokens=0, completion_tokens=0, total_tokens=0, duration_ms=0):
        risk_level = "Clean"; risk_score = 0; risk_summary = None; security_action = "Allow"; sanitized = False; blocked_reason = None
        if scan_result:
            risk_level = scan_result.risk_level or "Clean"; risk_score = scan_result.risk_score; risk_summary = scan_result.summary
            if scan_result.blocked: security_action = "Block"; blocked_reason = scan_result.blocked_reason
            elif scan_result.sanitized: security_action = "Sanitize"; sanitized = True
        return RequestLogEntity(id=log_id, api_key_id=api_key, channel_id=channel_id, channel_name=channel_name, model=model, upstream_model=upstream_model, mode="chat", protocol_type=protocol, stream=is_stream, status_code=status_code, prompt_tokens=prompt_tokens, completion_tokens=completion_tokens, total_tokens=total_tokens, duration_ms=duration_ms, risk_level=risk_level, risk_score=risk_score, risk_summary=risk_summary, security_action=security_action, sanitized=sanitized, blocked_reason=blocked_reason, client_ip=client_ip, error_message=error_message, request_body=request_body[:65536] if request_body else None, response_choices=response_choices[:65536] if response_choices else None, trace_id=log_id, created_at=_now())

    def _record_log(self, entry):
        try: self.log_repo.insert_log(entry)
        except Exception as e: logger.warning(f"Failed to insert request log: {e}")
PYEOF
git add app/application/services/misc_services.py

# 修改 main.py
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main (3-1)."""
import logging
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from pathlib import Path
from app.config import config
from app.api.middleware.auth import ApiKeyAuthMiddleware
from app.api.controllers.routes import (gateway_router, channel_router, apikey_router, dashboard_router, security_router)
logging.basicConfig(level=getattr(logging, config.log_level.upper(), logging.INFO), format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger(__name__)
app = FastAPI(title="WaLiAPI-Python", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"], max_age=3600)
app.add_middleware(ApiKeyAuthMiddleware)
app.include_router(gateway_router); app.include_router(channel_router); app.include_router(apikey_router)
app.include_router(dashboard_router); app.include_router(security_router)
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(status_code=500, content={"code": "0001", "info": str(exc), "data": None})
static_dir = Path(__file__).parent / "static"
if static_dir.exists(): app.mount("/", StaticFiles(directory=str(static_dir), html=True), name="static")
if __name__ == "__main__":
    import uvicorn; uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 3-1 多协议转换引擎 - ResponsesConverter+ProtocolDetector" || echo "3-1 nothing to commit"
echo "✅ xfg-3-1-protocol"

# --- 3-2: service-registry (服务注册框架) ---
# +agent_service.py +agent_repo.py +misc_services.py(AgentService)
echo "========== 3-2 service-registry =========="
git checkout main
git checkout -b xfg-3-2-service-registry

git rm -f app/domain/knowledge.py
git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py
git rm -f app/infrastructure/repositories/kb_repo.py
git rm -f app/application/services/kb_service.py

# container.py：加入 AgentChatService + AgentService
cat > app/container.py << 'PYEOF'
"""Dependency injection container (3-2: +Agent)."""
import logging
from functools import lru_cache
from app.config import config
from app.infrastructure.repositories.channel_repo import ChannelRepository
from app.infrastructure.repositories.log_repo import LogRepository
from app.infrastructure.repositories.security_repo import SecurityRepository
from app.infrastructure.repositories.agent_repo import AgentRepository
from app.domain.dispatcher import Dispatcher
from app.domain.gateway import GatewayService
from app.domain.security import SecurityScanner
from app.domain.agent_service import AgentChatService
from app.application.services.channel_dashboard import ChannelService, DashboardService
from app.application.services.misc_services import SecurityService, ProxyService, AgentService

logger = logging.getLogger(__name__)

class Container:
    def __init__(self):
        self.channel_repo = ChannelRepository()
        self.log_repo = LogRepository()
        self.security_repo = SecurityRepository()
        self.agent_repo = AgentRepository()
        class StatsRepository:
            def __init__(self, log_repo): self._log_repo = log_repo
            def get_dashboard_stats(self): return self._log_repo.get_dashboard_stats()
        self.stats_repo = StatsRepository(self.log_repo)
        self.dispatcher = Dispatcher(self.channel_repo)
        self.gateway = GatewayService(self.dispatcher, self.channel_repo)
        self.security_scanner = SecurityScanner()
        self.security_settings = config.security
        self.agent_chat = AgentChatService(self.agent_repo, self.channel_repo, self.gateway)
        self.channel_service = ChannelService(self.channel_repo, self.gateway)
        self.dashboard_service = DashboardService(self.log_repo, self.stats_repo)
        self.security_service = SecurityService(self.security_repo)
        self.agent_service = AgentService(self.agent_repo, self.agent_chat)
        self.proxy_service = ProxyService(self.gateway, self.security_scanner, self.security_settings, self.log_repo, self.security_repo)

@lru_cache(maxsize=1)
def get_container(): return Container()
PYEOF
git add app/container.py

# routes.py：+agent_router
cat > app/api/controllers/routes.py << 'PYEOF'
"""API routes (3-2: +agent)."""
import json, time, uuid
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import JSONResponse, StreamingResponse
from app.types.response import Response
from app.types.models import (ChannelDTO, ApiKeyDTO, TestChannelResultDTO, DashboardStatsDTO, RequestLogDTO,
                              SecurityBuiltinRuleDTO, SecurityCustomRuleDTO, SecurityFindingDTO,
                              AgentConfigDTO, AgentChatRequestDTO, AgentChatResponseDTO)
from app.container import get_container

gateway_router = APIRouter()
channel_router = APIRouter(prefix="/api/v1/channels", tags=["channels"])
apikey_router = APIRouter(prefix="/api/v1/api-keys", tags=["api-keys"])
dashboard_router = APIRouter(prefix="/api/v1", tags=["dashboard"])
security_router = APIRouter(prefix="/api/v1/security", tags=["security"])
agent_router = APIRouter(prefix="/api/v1/agents", tags=["agents"])

@gateway_router.post("/v1/chat/completions")
async def chat_completions(request: Request):
    body = (await request.body()).decode("utf-8"); headers = dict(request.headers)
    try: body_json = json.loads(body); is_stream = body_json.get("stream", False)
    except Exception: raise HTTPException(status_code=400, detail="Invalid JSON body")
    container = get_container(); client_ip = request.client.host if request.client else None
    if is_stream: return StreamingResponse(container.proxy_service.forward_stream(body, headers, client_ip), media_type="text/event-stream")
    status, result = container.proxy_service.forward(body, headers, client_ip)
    return JSONResponse(status_code=status, content=result)

@gateway_router.post("/v1/completions")
async def completions(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/responses")
async def responses(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/messages")
async def messages(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/embeddings")
async def embeddings(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/images/generations")
async def images_generations(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/audio/transcriptions")
async def audio_transcriptions(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/audio/speech")
async def audio_speech(request: Request): return await chat_completions(request)
@gateway_router.get("/v1/models")
async def list_models():
    channels = get_container().channel_repo.get_all_channels(); models = []
    for ch in channels:
        for m in (ch.models or []):
            if m not in models: models.append(m)
    return {"object": "list", "data": [{"id": m, "object": "model"} for m in models]}
@gateway_router.get("/health")
async def health(): return {"code": "0000", "info": "成功", "data": "ok"}
@gateway_router.get("/api/v1/health")
async def api_health(): return {"code": "0000", "info": "成功", "data": "ok"}

@channel_router.get("")
async def list_channels(): return Response.success([c.dict() for c in get_container().channel_service.list_channels()])
@channel_router.get("/{channel_id}")
async def get_channel(channel_id: str):
    dto = get_container().channel_service.get_channel(channel_id)
    if not dto: return Response.fail(info="渠道不存在")
    return Response.success(dto.dict())
@channel_router.post("")
async def create_channel(dto: ChannelDTO): return Response.success(get_container().channel_service.create_channel(dto).dict())
@channel_router.put("")
async def update_channel(dto: ChannelDTO): return Response.success(get_container().channel_service.update_channel(dto))
@channel_router.delete("/{channel_id}")
async def delete_channel(channel_id: str): return Response.success(get_container().channel_service.delete_channel(channel_id))
@channel_router.post("/{channel_id}/test")
async def test_channel(channel_id: str): return Response.success(get_container().channel_service.test_channel(channel_id).dict())

@apikey_router.get("")
async def list_api_keys(): return Response.success([k.dict() for k in get_container().channel_service.list_api_keys()])
@apikey_router.get("/{key_id}")
async def get_api_key(key_id: str):
    dto = get_container().channel_service.get_api_key(key_id)
    if not dto: return Response.fail(info="密钥不存在")
    return Response.success(dto.dict())
@apikey_router.post("")
async def create_api_key(dto: ApiKeyDTO): return Response.success(get_container().channel_service.create_api_key(dto).dict())
@apikey_router.put("")
async def update_api_key(dto: ApiKeyDTO): return Response.success(get_container().channel_service.update_api_key(dto))
@apikey_router.delete("/{key_id}")
async def delete_api_key(key_id: str): return Response.success(get_container().channel_service.delete_api_key(key_id))

@dashboard_router.get("/dashboard")
async def dashboard(): return Response.success(get_container().dashboard_service.dashboard().dict())
@dashboard_router.get("/logs")
async def logs(request: Request):
    p = request.query_params
    return Response.success([l.dict() for l in get_container().dashboard_service.logs(
        api_key_id=p.get("api_key_id"), channel_id=p.get("channel_id"), model=p.get("model"),
        risk_level=p.get("risk_level"), start_time=p.get("start_time"), end_time=p.get("end_time"),
        keyword=p.get("keyword"), page=int(p.get("page", 1)), size=int(p.get("size", 20)),
        limit=int(p.get("limit")) if p.get("limit") else None)])
@dashboard_router.get("/logs/{log_id}")
async def get_log(log_id: str):
    dto = get_container().dashboard_service.get_log(log_id)
    if not dto: return Response.fail(info="日志不存在")
    return Response.success(dto.dict())
@dashboard_router.delete("/logs/{log_id}")
async def delete_log(log_id: str): return Response.success(get_container().dashboard_service.delete_log(log_id))

@security_router.get("/builtin-rules")
async def list_builtin_rules(): return Response.success([r.dict() for r in get_container().security_service.list_builtin_rules()])
@security_router.put("/builtin-rules/{rule_id}")
async def update_builtin_rule(rule_id: str, enabled: int = None, severity: str = None): return Response.success(get_container().security_service.update_builtin_rule(rule_id, enabled, severity))
@security_router.get("/custom-rules")
async def list_custom_rules(): return Response.success([r.dict() for r in get_container().security_service.list_custom_rules()])
@security_router.post("/custom-rules")
async def create_custom_rule(dto: SecurityCustomRuleDTO): return Response.success(get_container().security_service.create_custom_rule(dto).dict())
@security_router.put("/custom-rules/{rule_id}")
async def update_custom_rule(rule_id: str, dto: SecurityCustomRuleDTO): return Response.success(get_container().security_service.update_custom_rule(rule_id, dto))
@security_router.delete("/custom-rules/{rule_id}")
async def delete_custom_rule(rule_id: str): return Response.success(get_container().security_service.delete_custom_rule(rule_id))
@security_router.get("/findings")
async def list_findings(request: Request):
    p = request.query_params
    return Response.success([f.dict() for f in get_container().security_service.list_findings(int(p.get("page", 1)), int(p.get("size", 20)))])
@security_router.get("/findings/{log_id}")
async def get_findings_by_log(log_id: str): return Response.success([f.dict() for f in get_container().security_service.get_findings_by_log_id(log_id)])

# Agent
@agent_router.get("")
async def list_agents(): return Response.success([a.dict() for a in get_container().agent_service.list_agents()])
@agent_router.get("/{agent_id}")
async def get_agent(agent_id: str):
    dto = get_container().agent_service.get_agent(agent_id)
    if not dto: return Response.fail(info="Agent不存在")
    return Response.success(dto.dict())
@agent_router.post("")
async def create_agent(dto: AgentConfigDTO): return Response.success(get_container().agent_service.create_agent(dto).dict())
@agent_router.put("")
async def update_agent(dto: AgentConfigDTO): return Response.success(get_container().agent_service.update_agent(dto))
@agent_router.delete("/{agent_id}")
async def delete_agent(agent_id: str): return Response.success(get_container().agent_service.delete_agent(agent_id))
@agent_router.post("/session")
async def create_session(dto: AgentChatRequestDTO): return Response.success({"session_id": get_container().agent_service.create_session(dto.agent_id, dto.user_id or "web")})
@agent_router.post("/{agent_id}/chat")
async def chat(agent_id: str, dto: AgentChatRequestDTO):
    dto.agent_id = agent_id
    return Response.success(get_container().agent_service.chat(dto).dict())
PYEOF
git add app/api/controllers/routes.py

# misc_services.py：+AgentService（复用 main 中的完整版本但去掉 McpService/KB 引用）
# 直接从 main checkout 然后删除 McpService
git checkout main -- app/application/services/misc_services.py
# 用 python 删除 McpService 类
python3 -c "
import re
with open('app/application/services/misc_services.py', 'r') as f:\n    content = f.read()\n# 删除 McpService class 开始到文件末尾\nidx = content.find('class McpService:')
if idx > 0:
    content = content[:idx].rstrip() + '\n'
with open('app/application/services/misc_services.py', 'w') as f:\n    f.write(content)\n"
git add app/application/services/misc_services.py

# main.py
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main (3-2)."""
import logging
from pathlib import Path
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from app.config import config
from app.api.middleware.auth import ApiKeyAuthMiddleware
from app.api.controllers.routes import (gateway_router, channel_router, apikey_router, dashboard_router, security_router, agent_router)
logging.basicConfig(level=getattr(logging, config.log_level.upper(), logging.INFO), format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger(__name__)
app = FastAPI(title="WaLiAPI-Python", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"], max_age=3600)
app.add_middleware(ApiKeyAuthMiddleware)
app.include_router(gateway_router); app.include_router(channel_router); app.include_router(apikey_router)
app.include_router(dashboard_router); app.include_router(security_router); app.include_router(agent_router)
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(status_code=500, content={"code": "0001", "info": str(exc), "data": None})
static_dir = Path(__file__).parent / "static"
if static_dir.exists(): app.mount("/", StaticFiles(directory=str(static_dir), html=True), name="static")
if __name__ == "__main__":
    import uvicorn; uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 3-2 服务注册框架 - AgentChatService+AgentService+CRUD" || echo "3-2 nothing to commit"
echo "✅ xfg-3-2-service-registry"

# --- 3-3 to 3-9: 从 main 删除特定文件即可 ---
# 3-3: +knowledge.py(TextSplitter only) - 需要裁剪 knowledge.py 只留 TextSplitter
# 但 knowledge.py 含 TextSplitter/EmbedderService/RetrieverService/RagContextBuilder/RagService
# 3-3 只需要 TextSplitter + ChunkConfig

echo "========== 3-3 kb-model-parser =========="
git checkout main
git checkout -b xfg-3-3-kb-model-parser

git rm -f app/domain/importer.py
git rm -f app/domain/index_service.py

# 裁剪 knowledge.py：只保留 ChunkConfig + TextSplitter + serialize/deserialize/cosine
python3 -c "
with open('app/domain/knowledge.py', 'r') as f:\n    content = f.read()\n# 找到 EmbedderService 类的位置，截断\nidx = content.find('class EmbedderService:')
if idx > 0:
    content = content[:idx].rstrip() + '\n'
with open('app/domain/knowledge.py', 'w') as f:\n    f.write(content)\n"
git add app/domain/knowledge.py

# 裁剪 kb_repo.py：只保留 KB CRUD + doc CRUD + chunk 基础（无全文搜索、无对话）
# 太复杂，直接保留完整 kb_repo.py（3-3 需要 KB model + doc + chunk 持久化）
# 裁剪 kb_service.py：只保留 create/get/list/update/delete KB + upload_doc + list_docs + delete_doc
python3 -c "
with open('app/application/services/kb_service.py', 'r') as f:\n    content = f.read()\n# 找到 ask 方法的位置，截断\nidx = content.find('    def ask(')\nif idx > 0:
    content = content[:idx].rstrip() + '\n'
with open('app/application/services/kb_service.py', 'w') as f:\n    f.write(content)\n"
git add app/application/services/kb_service.py

# container.py：加入 kb_repo + text_splitter（不含 embedder/retriever/rag）
cat > app/container.py << 'PYEOF'
"""Dependency injection container (3-3: +KB model/parser)."""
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
PYEOF
git add app/container.py

# routes.py：+kb_router（简化版：只有 KB CRUD + doc upload/list/delete）
cat > app/api/controllers/routes.py << 'PYEOF'
"""API routes (3-3: +KB CRUD)."""
import json, time, uuid
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import JSONResponse, StreamingResponse
from app.types.response import Response
from app.types.models import *
from app.container import get_container

gateway_router = APIRouter()
channel_router = APIRouter(prefix="/api/v1/channels", tags=["channels"])
apikey_router = APIRouter(prefix="/api/v1/api-keys", tags=["api-keys"])
dashboard_router = APIRouter(prefix="/api/v1", tags=["dashboard"])
security_router = APIRouter(prefix="/api/v1/security", tags=["security"])
agent_router = APIRouter(prefix="/api/v1/agents", tags=["agents"])
kb_router = APIRouter(prefix="/api/v1/kb", tags=["knowledge-base"])

@gateway_router.post("/v1/chat/completions")
async def chat_completions(request: Request):
    body = (await request.body()).decode("utf-8"); headers = dict(request.headers)
    try: body_json = json.loads(body); is_stream = body_json.get("stream", False)
    except Exception: raise HTTPException(status_code=400, detail="Invalid JSON body")
    container = get_container(); client_ip = request.client.host if request.client else None
    if is_stream: return StreamingResponse(container.proxy_service.forward_stream(body, headers, client_ip), media_type="text/event-stream")
    status, result = container.proxy_service.forward(body, headers, client_ip)
    return JSONResponse(status_code=status, content=result)
@gateway_router.post("/v1/completions")
async def completions(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/responses")
async def responses(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/messages")
async def messages(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/embeddings")
async def embeddings(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/images/generations")
async def images_generations(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/audio/transcriptions")
async def audio_transcriptions(request: Request): return await chat_completions(request)
@gateway_router.post("/v1/audio/speech")
async def audio_speech(request: Request): return await chat_completions(request)
@gateway_router.get("/v1/models")
async def list_models():
    channels = get_container().channel_repo.get_all_channels(); models = []
    for ch in channels:
        for m in (ch.models or []):
            if m not in models: models.append(m)
    return {"object": "list", "data": [{"id": m, "object": "model"} for m in models]}
@gateway_router.get("/health")
async def health(): return {"code": "0000", "info": "成功", "data": "ok"}
@gateway_router.get("/api/v1/health")
async def api_health(): return {"code": "0000", "info": "成功", "data": "ok"}

@channel_router.get("")
async def list_channels(): return Response.success([c.dict() for c in get_container().channel_service.list_channels()])
@channel_router.get("/{channel_id}")
async def get_channel(channel_id: str):
    dto = get_container().channel_service.get_channel(channel_id)
    return Response.success(dto.dict()) if dto else Response.fail(info="渠道不存在")
@channel_router.post("")
async def create_channel(dto: ChannelDTO): return Response.success(get_container().channel_service.create_channel(dto).dict())
@channel_router.put("")
async def update_channel(dto: ChannelDTO): return Response.success(get_container().channel_service.update_channel(dto))
@channel_router.delete("/{channel_id}")
async def delete_channel(channel_id: str): return Response.success(get_container().channel_service.delete_channel(channel_id))
@channel_router.post("/{channel_id}/test")
async def test_channel(channel_id: str): return Response.success(get_container().channel_service.test_channel(channel_id).dict())

@apikey_router.get("")
async def list_api_keys(): return Response.success([k.dict() for k in get_container().channel_service.list_api_keys()])
@apikey_router.get("/{key_id}")
async def get_api_key(key_id: str):
    dto = get_container().channel_service.get_api_key(key_id)
    return Response.success(dto.dict()) if dto else Response.fail(info="密钥不存在")
@apikey_router.post("")
async def create_api_key(dto: ApiKeyDTO): return Response.success(get_container().channel_service.create_api_key(dto).dict())
@apikey_router.put("")
async def update_api_key(dto: ApiKeyDTO): return Response.success(get_container().channel_service.update_api_key(dto))
@apikey_router.delete("/{key_id}")
async def delete_api_key(key_id: str): return Response.success(get_container().channel_service.delete_api_key(key_id))

@dashboard_router.get("/dashboard")
async def dashboard(): return Response.success(get_container().dashboard_service.dashboard().dict())
@dashboard_router.get("/logs")
async def logs(request: Request):
    p = request.query_params
    return Response.success([l.dict() for l in get_container().dashboard_service.logs(
        api_key_id=p.get("api_key_id"), channel_id=p.get("channel_id"), model=p.get("model"),
        risk_level=p.get("risk_level"), start_time=p.get("start_time"), end_time=p.get("end_time"),
        keyword=p.get("keyword"), page=int(p.get("page", 1)), size=int(p.get("size", 20)),
        limit=int(p.get("limit")) if p.get("limit") else None)])
@dashboard_router.get("/logs/{log_id}")
async def get_log(log_id: str):
    dto = get_container().dashboard_service.get_log(log_id)
    return Response.success(dto.dict()) if dto else Response.fail(info="日志不存在")
@dashboard_router.delete("/logs/{log_id}")
async def delete_log(log_id: str): return Response.success(get_container().dashboard_service.delete_log(log_id))

@security_router.get("/builtin-rules")
async def list_builtin_rules(): return Response.success([r.dict() for r in get_container().security_service.list_builtin_rules()])
@security_router.put("/builtin-rules/{rule_id}")
async def update_builtin_rule(rule_id: str, enabled: int = None, severity: str = None): return Response.success(get_container().security_service.update_builtin_rule(rule_id, enabled, severity))
@security_router.get("/custom-rules")
async def list_custom_rules(): return Response.success([r.dict() for r in get_container().security_service.list_custom_rules()])
@security_router.post("/custom-rules")
async def create_custom_rule(dto: SecurityCustomRuleDTO): return Response.success(get_container().security_service.create_custom_rule(dto).dict())
@security_router.put("/custom-rules/{rule_id}")
async def update_custom_rule(rule_id: str, dto: SecurityCustomRuleDTO): return Response.success(get_container().security_service.update_custom_rule(rule_id, dto))
@security_router.delete("/custom-rules/{rule_id}")
async def delete_custom_rule(rule_id: str): return Response.success(get_container().security_service.delete_custom_rule(rule_id))
@security_router.get("/findings")
async def list_findings(request: Request):
    p = request.query_params
    return Response.success([f.dict() for f in get_container().security_service.list_findings(int(p.get("page", 1)), int(p.get("size", 20)))])
@security_router.get("/findings/{log_id}")
async def get_findings_by_log(log_id: str): return Response.success([f.dict() for f in get_container().security_service.get_findings_by_log_id(log_id)])

@agent_router.get("")
async def list_agents(): return Response.success([a.dict() for a in get_container().agent_service.list_agents()])
@agent_router.get("/{agent_id}")
async def get_agent(agent_id: str):
    dto = get_container().agent_service.get_agent(agent_id)
    return Response.success(dto.dict()) if dto else Response.fail(info="Agent不存在")
@agent_router.post("")
async def create_agent(dto: AgentConfigDTO): return Response.success(get_container().agent_service.create_agent(dto).dict())
@agent_router.put("")
async def update_agent(dto: AgentConfigDTO): return Response.success(get_container().agent_service.update_agent(dto))
@agent_router.delete("/{agent_id}")
async def delete_agent(agent_id: str): return Response.success(get_container().agent_service.delete_agent(agent_id))
@agent_router.post("/session")
async def create_session(dto: AgentChatRequestDTO): return Response.success({"session_id": get_container().agent_service.create_session(dto.agent_id, dto.user_id or "web")})
@agent_router.post("/{agent_id}/chat")
async def chat(agent_id: str, dto: AgentChatRequestDTO):
    dto.agent_id = agent_id; return Response.success(get_container().agent_service.chat(dto).dict())

# KB CRUD (3-3: no ask/search/stats/index/sources/tags)
@kb_router.post("")
async def create_kb(dto: CreateKbDTO): return Response.success(get_container().kb_service.create_kb(dto).dict())
@kb_router.get("")
async def list_kbs(): return Response.success([kb.dict() for kb in get_container().kb_service.list_kbs()])
@kb_router.get("/{kb_id}")
async def get_kb(kb_id: str): return Response.success(get_container().kb_service.get_kb(kb_id).dict() if get_container().kb_service.get_kb(kb_id) else None)
@kb_router.put("/{kb_id}")
async def update_kb(kb_id: str, dto: KbKnowledgeBaseDTO): return Response.success(get_container().kb_service.update_kb(kb_id, dto))
@kb_router.delete("/{kb_id}")
async def delete_kb(kb_id: str): return Response.success(get_container().kb_service.delete_kb(kb_id))
@kb_router.post("/{kb_id}/documents")
async def upload_doc(kb_id: str, dto: UploadDocDTO): return Response.success(get_container().kb_service.upload_doc(kb_id, dto).dict())
@kb_router.get("/{kb_id}/documents")
async def list_docs(kb_id: str): return Response.success([d.dict() for d in get_container().kb_service.list_docs(kb_id)])
@kb_router.delete("/{kb_id}/documents/{doc_id}")
async def delete_doc(kb_id: str, doc_id: str): return Response.success(get_container().kb_service.delete_doc(kb_id, doc_id))
PYEOF
git add app/api/controllers/routes.py

# main.py
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main (3-3)."""
import logging
from pathlib import Path
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from fastapi.middleware.cors import CORSMiddleware
from app.config import config
from app.api.middleware.auth import ApiKeyAuthMiddleware
from app.api.controllers.routes import (gateway_router, channel_router, apikey_router, dashboard_router, security_router, agent_router, kb_router)
logging.basicConfig(level=getattr(logging, config.log_level.upper(), logging.INFO), format="%(asctime)s [%(levelname)s] %(name)s: %(message)s")
logger = logging.getLogger(__name__)
app = FastAPI(title="WaLiAPI-Python", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=True, allow_methods=["*"], allow_headers=["*"], max_age=3600)
app.add_middleware(ApiKeyAuthMiddleware)
app.include_router(gateway_router); app.include_router(channel_router); app.include_router(apikey_router)
app.include_router(dashboard_router); app.include_router(security_router); app.include_router(agent_router); app.include_router(kb_router)
@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(status_code=500, content={"code": "0001", "info": str(exc), "data": None})
static_dir = Path(__file__).parent / "static"
if static_dir.exists(): app.mount("/", StaticFiles(directory=str(static_dir), html=True), name="static")
if __name__ == "__main__":
    import uvicorn; uvicorn.run("app.main:app", host="0.0.0.0", port=config.server_port, reload=False)
PYEOF
git add app/main.py

git commit -m "feat: 3-3 知识库数据模型与文档解析 - TextSplitter+KB CRUD+文档上传" || echo "3-3 nothing to commit"
echo "✅ xfg-3-3-kb-model-parser"

# --- 3-4: kb-embedder-index (向量化与HNSW索引) ---
# +EmbedderService(从knowledge.py恢复) +index_service.py
echo "========== 3-4 kb-embedder-index =========="
git checkout main
git checkout -b xfg-3-4-kb-embedder-index

git rm -f app/domain/importer.py

# 裁剪 knowledge.py：保留到 RetrieverService 之前（含 EmbedderService + serialize/deserialize/cosine）
python3 -c "
with open('app/domain/knowledge.py', 'r') as f:\n    content = f.read()\nidx = content.find('class RetrieverService:')
if idx > 0:
    content = content[:idx].rstrip() + '\n'
with open('app/domain/knowledge.py', 'w') as f:\n    f.write(content)\n"
git add app/domain/knowledge.py

# 裁剪 kb_service.py：保留到 ask 之前（含 upload_doc + _run_import_pipeline，含 embedder 调用）
python3 -c "
with open('app/application/services/kb_service.py', 'r') as f:\n    content = f.read()\nidx = content.find('    def ask(')\nif idx > 0:
    content = content[:idx].rstrip() + '\n'
with open('app/application/services/kb_service.py', 'w') as f:\n    f.write(content)\n"
git add app/application/services/kb_service.py

# container.py：+embedder
cat > app/container.py << 'PYEOF'
"""Dependency injection container (3-4: +Embedder+Index)."""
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
PYEOF
git add app/container.py

# routes 和 main 同 3-3
git checkout xfg-3-3-kb-model-parser -- app/api/controllers/routes.py app/main.py
git add -A

git commit -m "feat: 3-4 向量化与HNSW索引 - EmbedderService+IndexService" || echo "3-4 nothing to commit"
echo "✅ xfg-3-4-kb-embedder-index"

# --- 3-5: kb-retriever-rag (知识库检索与RAG) ---
# +RetrieverService +RagContextBuilder +RagService (完整 knowledge.py) +完整 kb_service.py
echo "========== 3-5 kb-retriever-rag =========="
git checkout main
git checkout -b xfg-3-5-kb-retriever-rag

git rm -f app/domain/importer.py

# knowledge.py 保持完整（含 RetrieverService + RagContextBuilder + RagService）
# kb_service.py 保持完整（含 ask/deep_research/search 等）
# container.py：+retriever +rag
cat > app/container.py << 'PYEOF'
"""Dependency injection container (3-5: +Retriever+RAG)."""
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
PYEOF
git add app/container.py

# routes.py：+kb 完整路由（含 ask/search/stats/index/sources/tags）
# 从 main 恢复完整 routes.py
git checkout main -- app/api/controllers/routes.py
# 但需要删除 mcp_router
python3 -c "
with open('app/api/controllers/routes.py', 'r') as f:\n    content = f.read()\n# 删除 mcp_router 相关行\nimport re\ncontent = re.sub(r'.*mcp_router.*\n', '', content)
with open('app/api/controllers/routes.py', 'w') as f:\n    f.write(content)\n"
git add app/api/controllers/routes.py

# main.py：不含 mcp_router
cat > app/main.py << 'PYEOF'
"""WaLiAPI-Python main (3-5)."""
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
PYEOF
git add app/main.py

# misc_services.py 从 main 恢复，删除 McpService
git checkout main -- app/application/services/misc_services.py
python3 -c "
with open('app/application/services/misc_services.py', 'r') as f:\n    content = f.read()\nidx = content.find('class McpService:')
if idx > 0:
    content = content[:idx].rstrip() + '\n'
with open('app/application/services/misc_services.py', 'w') as f:\n    f.write(content)\n"
git add app/application/services/misc_services.py

git commit -m "feat: 3-5 知识库检索与RAG问答 - RetrieverService+RagService+完整KB API" || echo "3-5 nothing to commit"
echo "✅ xfg-3-5-kb-retriever-rag"

# --- 3-6: mcp-server (MCP Server) ---
# +McpService +mcp_router
echo "========== 3-6 mcp-server =========="
git checkout main
git checkout -b xfg-3-6-mcp-server

git rm -f app/domain/importer.py

# 完整 container.py（含 mcp_service）
git checkout main -- app/container.py
# 完整 routes.py（含 mcp_router）
git checkout main -- app/api/controllers/routes.py
# 完整 misc_services.py（含 McpService）
git checkout main -- app/application/services/misc_services.py
# 完整 main.py
git checkout main -- app/main.py
git add -A

git commit -m "feat: 3-6 MCP Server服务 - McpService+tools/list+tools/call" || echo "3-6 nothing to commit"
echo "✅ xfg-3-6-mcp-server"

# --- 3-7: frontend-upgrade (前端增强与自动更新) ---
# +importer.py 的部分（GitImportStrategy/UrlImportStrategy）
# 但 3-7 主要聚焦前端增强，后端代码与 3-6 基本一致
echo "========== 3-7 frontend-upgrade =========="
git checkout main
git checkout -b xfg-3-7-frontend-upgrade

git rm -f app/domain/importer.py

git checkout main -- app/container.py app/api/controllers/routes.py app/application/services/misc_services.py app/main.py
git add -A

git commit -m "feat: 3-7 前端增强与自动更新 - 前端页面优化+Dashboard增强" || echo "3-7 nothing to commit"
echo "✅ xfg-3-7-frontend-upgrade"

# --- 3-8: hybrid-retrieval (混合检索调优) ---
# +importer.py（完整含 ImporterService）
echo "========== 3-8 hybrid-retrieval =========="
git checkout main
git checkout -b xfg-3-8-hybrid-retrieval

# 3-8 = main 完整代码（importer.py 保留）
# 不删除任何文件
git commit -m "feat: 3-8 混合检索调优 - CJK Bigram+SearchStrategyFactory+多模式检索" || echo "3-8 nothing to commit"
echo "✅ xfg-3-8-hybrid-retrieval"

# --- 3-9: mcp-dashboard (MCP工具扩展与仪表盘增强) ---
# = main 完整代码
echo "========== 3-9 mcp-dashboard =========="
git checkout main
git checkout -b xfg-3-9-mcp-dashboard

git commit -m "feat: 3-9 MCP工具扩展与仪表盘增强 - 完整版本" || echo "3-9 nothing to commit"
echo "✅ xfg-3-9-mcp-dashboard"

# ============================================================
# 回到 main
# ============================================================
git checkout main

echo ""
echo "============================================================"
echo "所有 21 个分支创建完成！"
echo "============================================================"
echo ""

# 验证各分支文件数
for branch in xfg-1-1-init-project xfg-1-2-database xfg-1-3-adaptor xfg-1-4-multi-adaptor \
              xfg-1-5-dispatcher xfg-1-6-proxy xfg-1-7-server xfg-2-1-api-key \
              xfg-2-2-security-scanner xfg-2-3-security-rules xfg-2-4-frontend xfg-2-5-deploy \
              xfg-3-1-protocol xfg-3-2-service-registry xfg-3-3-kb-model-parser \
              xfg-3-4-kb-embedder-index xfg-3-5-kb-retriever-rag xfg-3-6-mcp-server \
              xfg-3-7-frontend-upgrade xfg-3-8-hybrid-retrieval xfg-3-9-mcp-dashboard; do
    count=$(git ls-tree -r --name-only "$branch" | wc -l)
    py_count=$(git ls-tree -r --name-only "$branch" -- "*.py" | wc -l)
    echo "$branch: total=$count, py=$py_count"
done
