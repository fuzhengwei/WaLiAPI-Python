"""KB, Security, Agent, and Proxy application services."""
import uuid
import json
import base64
import logging
import threading
from datetime import datetime, timezone
from typing import List, Optional

from app.types.models import (
    CreateKbDTO, KbKnowledgeBaseDTO, UploadDocDTO, KbDocumentDTO,
    KbAskRequestDTO, KbAskResponseDTO, KbSearchRequestDTO, KbSearchResultDTO,
    KbStatsDTO, KbTagDTO, AgentConfigDTO, AgentChatRequestDTO, AgentChatResponseDTO,
    SecurityBuiltinRuleDTO, SecurityCustomRuleDTO, SecurityFindingDTO,
)
from app.domain.entities import (
    KbKnowledgeBaseEntity, KbDocumentEntity, KbChunkEntity, KbTaskEntity,
    AgentConfigEntity, SecurityBuiltinRuleEntity, SecurityCustomRuleEntity,
    RequestLogEntity, ProxyRequestEntity,
)
from app.domain.protocol import ProtocolDetector
from app.domain.security import SecurityScanner
from app.types.enums import RiskLevel

logger = logging.getLogger(__name__)


def _now():
    return datetime.now(timezone.utc).isoformat()


class KbService:
    def __init__(self, kb_repository, rag_service, text_splitter, embedder_service):
        self.repo = kb_repository
        self.rag = rag_service
        self.splitter = text_splitter
        self.embedder = embedder_service

    def create_kb(self, dto: CreateKbDTO):
        now = _now()
        entity = KbKnowledgeBaseEntity(
            id=str(uuid.uuid4()), name=dto.name, description=dto.description, tags=dto.tags,
            chunk_size=dto.chunk_size or 512, chunk_overlap=dto.chunk_overlap or 50,
            status=1, embedding_model=dto.embedding_model,
            embedding_channel_id=dto.embedding_channel_id, embedding_dim=0,
            index_status="none", created_at=now, updated_at=now,
        )
        self.repo.save_kb(entity)
        return self._to_kb_dto(entity)

    def get_kb(self, kb_id):
        return self._to_kb_dto(self.repo.find_kb_by_id(kb_id))

    def list_kbs(self):
        return [self._to_kb_dto(e) for e in self.repo.find_all_kb()]

    def update_kb(self, kb_id, dto: KbKnowledgeBaseDTO):
        entity = self.repo.find_kb_by_id(kb_id)
        if not entity: return False
        if dto.name is not None: entity.name = dto.name
        if dto.description is not None: entity.description = dto.description
        if dto.tags is not None: entity.tags = dto.tags
        if dto.chunk_size is not None: entity.chunk_size = dto.chunk_size
        if dto.chunk_overlap is not None: entity.chunk_overlap = dto.chunk_overlap
        if dto.status is not None: entity.status = dto.status
        if dto.embedding_model is not None: entity.embedding_model = dto.embedding_model
        if dto.embedding_channel_id is not None: entity.embedding_channel_id = dto.embedding_channel_id
        self.repo.update_kb(entity)
        return True

    def delete_kb(self, kb_id):
        self.repo.delete_kb_by_id(kb_id)
        return True

    def upload_doc(self, kb_id, dto: UploadDocDTO):
        now = _now()
        entity = KbDocumentEntity(
            id=str(uuid.uuid4()), kb_id=kb_id, name=dto.filename,
            source_type=dto.source_type or "file", source_path=dto.filename,
            status="pending", chunk_count=0, total_tokens=0, created_at=now, updated_at=now,
        )
        self.repo.save_doc(entity)
        task = KbTaskEntity(
            id=str(uuid.uuid4()), kb_id=kb_id, doc_id=entity.id, task_type="import",
            status="pending", progress=0, total_items=0, done_items=0, created_at=now,
        )
        self.repo.save_task(task)
        thread = threading.Thread(target=self._run_import_pipeline, args=(kb_id, entity.id, task.id, dto), daemon=True)
        thread.start()
        return self._to_doc_dto(entity)

    def _run_import_pipeline(self, kb_id, doc_id, task_id, dto):
        try:
            self.repo.update_task_status(task_id, "processing", None)
            kb = self.repo.find_kb_by_id(kb_id)
            if not kb:
                raise Exception("KB not found: " + kb_id)
            raw_content = dto.content
            try:
                content = base64.b64decode(raw_content).decode("utf-8")
            except Exception:
                content = raw_content
            from app.domain.knowledge import ChunkConfig
            chunk_config = ChunkConfig(chunk_size=kb.chunk_size, chunk_overlap=kb.chunk_overlap)
            metadata = {"filePath": dto.filename}
            chunks = self.splitter.split(content, dto.file_type or "txt", chunk_config, metadata)
            if not chunks:
                raise Exception("Empty content or no chunks")
            self.repo.update_doc_status(doc_id, "processing", None)
            embedding_model = kb.embedding_model or "text-embedding-3-small"
            chunk_contents = [c.content for c in chunks]
            from app.domain.knowledge import serialize_embedding
            embeddings = self.embedder.embed_batch(chunk_contents, embedding_model)
            now = _now()
            total_tokens = 0
            for i, chunk in enumerate(chunks):
                chunk.kb_id = kb_id
                chunk.doc_id = doc_id
                chunk.created_at = now
                if i < len(embeddings) and embeddings[i]:
                    chunk.embedding = serialize_embedding(embeddings[i])
                total_tokens += chunk.token_count or 0
                self.repo.update_task_progress(task_id, i + 1, int((i + 1) * 100.0 / len(chunks)))
            self.repo.save_chunk_batch(chunks)
            doc = self.repo.find_doc_by_id(doc_id)
            if doc:
                doc.chunk_count = len(chunks)
                doc.total_tokens = total_tokens
                doc.status = "ready"
                doc.updated_at = _now()
                self.repo.update_doc(doc)
            docs = self.repo.find_doc_by_kb_id(kb_id)
            all_chunks = self.repo.find_chunk_by_kb_id(kb_id)
            kb.doc_count = sum(1 for d in docs if d.status == "ready")
            kb.chunk_count = len(all_chunks)
            kb.total_tokens = sum(d.total_tokens for d in docs if d.status == "ready")
            kb.index_status = "ready"
            kb.updated_at = _now()
            self.repo.update_kb(kb)
            self.repo.update_task_status(task_id, "completed", None)
            logger.info(f"Import pipeline done: kbId={kb_id}, docId={doc_id}, chunks={len(chunks)}")
        except Exception as e:
            logger.error(f"Import pipeline failed: kbId={kb_id}, docId={doc_id}: {e}")
            self.repo.update_task_status(task_id, "failed", str(e))
            self.repo.update_doc_status(doc_id, "error", str(e))

    def list_docs(self, kb_id):
        return [self._to_doc_dto(e) for e in self.repo.find_doc_by_kb_id(kb_id)]

    def delete_doc(self, kb_id, doc_id):
        self.repo.delete_doc_by_id(doc_id)
        return True
