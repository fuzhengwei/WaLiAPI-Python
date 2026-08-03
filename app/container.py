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
