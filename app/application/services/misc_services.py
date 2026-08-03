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
