"""Knowledge base domain services: text splitter, embedder, retriever, RAG."""
import re
import math
import json
import struct
import logging
import uuid
from typing import List, Optional

from app.domain.entities import (
    KbChunkEntity, SearchResultEntity, RagAnswerEntity, ProxyRequestEntity,
)

logger = logging.getLogger(__name__)


class ChunkConfig:
    def __init__(self, chunk_size=512, chunk_overlap=50):
        self.chunk_size = chunk_size
        self.chunk_overlap = chunk_overlap


class TextSplitter:
    """Splits text into chunks with overlap, supports markdown heading-based splitting."""

    ASCII_CHARS_PER_TOKEN = 4.0
    NON_ASCII_CHARS_PER_TOKEN = 2.0

    def split(self, content, file_type, config, metadata=None):
        if not content or not content.strip():
            return []
        if config is None:
            config = ChunkConfig()
        if not file_type:
            file_type = ""
        lower = file_type.lower()
        if lower in ("md", "markdown"):
            return self._split_markdown(content, config, metadata)
        return self._split_text(content, config, metadata)

    def _split_text(self, content, config, metadata):
        chunks = []
        chunk_size = config.chunk_size
        overlap = config.chunk_overlap
        total_len = len(content)
        start = 0
        index = 0
        while start < total_len:
            end = min(start + chunk_size, total_len)
            if end < total_len:
                end = self._find_natural_boundary(content, start, end)
            chunk_content = content[start:end]
            token_count = self._estimate_tokens(chunk_content)
            meta = None
            if metadata:
                meta = json.dumps({"filePath": metadata.get("filePath", ""), "start": start, "end": end})
            chunks.append(KbChunkEntity(
                id=str(uuid.uuid4()), content=chunk_content, chunk_index=index,
                token_count=token_count, chunk_type="text",
                language=metadata.get("language") if metadata else None,
                metadata=meta,
            ))
            if end >= total_len:
                break
            start = max(end - overlap, start + 1)
            index += 1
        return chunks

    def _split_markdown(self, content, config, metadata):
        chunks = []
        lines = content.split("\n")
        current_section = []
        for line in lines:
            if line.startswith("#") and current_section:
                section_text = "\n".join(current_section)
                if len(section_text) > config.chunk_size:
                    chunks.extend(self._split_text(section_text, config, metadata))
                elif section_text.strip():
                    meta = None
                    if metadata:
                        meta = json.dumps({"filePath": metadata.get("filePath", ""), "heading": line.strip()})
                    chunks.append(KbChunkEntity(
                        id=str(uuid.uuid4()), content=section_text, chunk_index=len(chunks),
                        token_count=self._estimate_tokens(section_text), chunk_type="markdown",
                        metadata=meta,
                    ))
                current_section = [line]
            else:
                current_section.append(line)
        if current_section:
            section_text = "\n".join(current_section)
            if len(section_text) > config.chunk_size:
                chunks.extend(self._split_text(section_text, config, metadata))
            elif section_text.strip():
                meta = None
                if metadata:
                    meta = json.dumps({"filePath": metadata.get("filePath", "")})
                chunks.append(KbChunkEntity(
                    id=str(uuid.uuid4()), content=section_text, chunk_index=len(chunks),
                    token_count=self._estimate_tokens(section_text), chunk_type="markdown",
                    metadata=meta,
                ))
        return chunks

    def _find_natural_boundary(self, content, start, end):
        for i in range(end, start, -1):
            if i <= len(content) and content[i-1] in "\n.!? ":
                return i
        return end

    def _estimate_tokens(self, text):
        ascii_count = sum(1 for c in text if ord(c) < 128)
        non_ascii_count = len(text) - ascii_count
        return int(ascii_count / self.ASCII_CHARS_PER_TOKEN + non_ascii_count / self.NON_ASCII_CHARS_PER_TOKEN)
