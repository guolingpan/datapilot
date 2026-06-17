# 🧠 Agent 记忆系统完整设计

> 企业级智能 Agent 的记忆管理框架，参考 Mem0、Anthropic Long Context 等最新研究

---

## 📋 目录

1. [核心概念](#核心概念)
2. [数据存储架构](#数据存储架构)
3. [三种记忆类型](#三种记忆类型)
4. [记忆定义与提取](#记忆定义与提取)
5. [记忆写入与去重](#记忆写入与去重)
6. [记忆管理与清理](#记忆管理与清理)
7. [混合检索算法](#混合检索算法)
8. [遗忘机制](#遗忘机制)
9. [Prompt 注入](#prompt-注入)
10. [隐私与安全](#隐私与安全)
11. [完整四步流程](#完整四步流程)
12. [系统集成](#系统集成)

---

## 核心概念

### 记忆的三个维度

```
维度 1：时间跨度
┌─────────────────────────────┐
│ 短期记忆 (STM)              │ (秒~分钟)
│ ├─ 最近 N 轮对话            │
│ └─ 当前会话上下文           │
├─────────────────────────────┤
│ 长期记忆 (LTM)              │ (天~年)
│ ├─ 情节记忆（事件）         │
│ ├─ 语义记忆（知识）         │
│ └─ 程序性记忆（规则）       │
└─────────────────────────────┘

维度 2：记忆类型
┌──────────────────────────────┐
│ 情节记忆 (Episodic Memory)   │
│ 何时、何地、发生了什么       │
│ 示例：用户在 2024-04-13      │
│      下单了产品 X            │
├──────────────────────────────┤
│ 语义记忆 (Semantic Memory)   │
│ 概念、事实、知识             │
│ 示例：产品 X 的价格是 999 元 │
├──────────────────────────────┤
│ 程序性记忆 (Procedural Mem)  │
│ 如何做某事、规则、策略       │
│ 示例：用户偏好用信用卡支付   │
└──────────────────────────────┘

维度 3：记忆生命周期
┌─────────────────────────────┐
│ 新增 → 活跃 → 弱化 → 遗忘   │
│ 每次被使用时回到"活跃"状态   │
└─────────────────────────────┘
```

### 记忆的 5 个关键属性

每条记忆都应该包含：

```python
class Memory:
    id: str                    # 唯一标识
    user_id: str              # 用户隔离（必须）
    memory_type: str          # episodic/semantic/procedural
    content: str              # 记忆内容
    
    # 时间属性
    created_at: datetime      # 创建时间
    updated_at: datetime      # 更新时间
    expires_at: Optional[dt]  # 过期时间（TTL）
    
    # 重要性和强度
    importance_score: float   # 1-10，新增时的初始重要性
    strength: float          # 0-1，记忆强度（与遗忘机制绑定）
    access_count: int        # 被访问次数
    last_accessed_at: dt     # 最后访问时间
    
    # 向量表示（用于检索）
    embedding: np.ndarray    # 语义向量
    
    # 关系图
    related_memory_ids: List[str]  # 关联的其他记忆
    
    # 元数据
    source_conversation_id: str     # 来源对话
    metadata: dict                  # 其他元数据
```

---

## 数据存储架构

### 存储层设计

```
┌─────────────────────────────────────────────────────────┐
│                     应用层 (Prompt + 检索)              │
├─────────────────────────────────────────────────────────┤
│                     业务逻辑层                          │
├─────────────────────────────────────────────────────────┤
│                   记忆管理层 (Mem0)                      │
├──────────────────┬─────────────┬──────────────────────┤
│  短期记忆          │  长期记忆    │  辅助存储           │
│  ─────────        │  ─────────  │  ──────────         │
│ Redis/内存        │ PostgreSQL  │ ElasticSearch      │
│ ├─ 当前会话      │ ├─ 记忆表   │ ├─ 全文搜索       │
│ ├─ 对话历史       │ ├─ 向量表   │ ├─ 记忆索引      │
│ └─ 缓存值         │ ├─ TTL 表   │ └─ 分析统计      │
│                   │ └─ 关系图   │                    │
│ TTL: 小时级       │ TTL: 年级   │ TTL: 月级        │
└──────────────────┴─────────────┴──────────────────────┘

                    ↓ 向量化

                ┌──────────────┐
                │ Embedding DB │ (Milvus/Pinecone)
                │ (向量检索)    │
                └──────────────┘
```

### SQL 数据模型

```python
# backend/db/models/memory.py

from sqlalchemy import Column, String, Float, DateTime, Integer, JSON, ForeignKey
from sqlalchemy.ext.asyncio import AsyncSession
from datetime import datetime, timedelta
import uuid

class UserMemory(Base):
    """用户长期记忆存储"""
    __tablename__ = "user_memories"
    
    # 基本信息
    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(String(50), index=True, nullable=False)  # 隐私隔离
    conversation_id = Column(String(50), nullable=True)      # 来源对话
    
    # 内容和类型
    content = Column(Text, nullable=False)                   # 记忆内容
    memory_type = Column(
        Enum(MemoryType),  # episodic/semantic/procedural
        nullable=False,
        index=True
    )
    
    # 向量表示
    embedding = Column(Vector(1536))  # OpenAI embedding 维度
    embedding_model = Column(String(50), default="text-embedding-3-small")
    
    # 时间管理
    created_at = Column(DateTime, default=datetime.utcnow, index=True)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    expires_at = Column(DateTime, nullable=True)             # TTL
    
    # 记忆强度（艾宾浩斯曲线）
    importance_score = Column(Float, default=5.0)            # 1-10
    strength = Column(Float, default=1.0)                    # 0-1，用于遗忘计算
    access_count = Column(Integer, default=0)                # 被访问次数
    last_accessed_at = Column(DateTime, nullable=True)       # 最后访问时间
    
    # 关系和元数据
    related_memory_ids = Column(JSON, default=[])            # 关联记忆
    metadata = Column(JSON, default={})                      # 其他数据
    
    # 去重标记
    is_duplicate = Column(Boolean, default=False)
    duplicate_of_id = Column(String(36), nullable=True)      # 指向主记忆
    
    # 审核状态
    is_verified = Column(Boolean, default=False)             # 是否验证通过
    verification_notes = Column(Text, nullable=True)
    
    __table_args__ = (
        Index('idx_user_created', 'user_id', 'created_at'),
        Index('idx_user_type', 'user_id', 'memory_type'),
        Index('idx_user_expires', 'user_id', 'expires_at'),
    )


class MemoryAccessLog(Base):
    """记忆访问日志（用于统计强度）"""
    __tablename__ = "memory_access_logs"
    
    id = Column(Integer, primary_key=True)
    memory_id = Column(String(36), ForeignKey('user_memories.id'), index=True)
    user_id = Column(String(50), index=True)
    accessed_at = Column(DateTime, default=datetime.utcnow)
    context = Column(JSON)  # 访问上下文（问题、回答等）
    was_helpful = Column(Boolean)  # 这条记忆是否帮助了生成回答


class MemoryRelationship(Base):
    """记忆关系图"""
    __tablename__ = "memory_relationships"
    
    id = Column(Integer, primary_key=True)
    user_id = Column(String(50), index=True)
    source_memory_id = Column(String(36), ForeignKey('user_memories.id'))
    target_memory_id = Column(String(36), ForeignKey('user_memories.id'))
    
    relationship_type = Column(String(50))  # related/causes/contradicts/refines
    strength = Column(Float)                # 关系强度
    
    __table_args__ = (
        UniqueConstraint('source_memory_id', 'target_memory_id'),
    )


class ShortTermMemory(Base):
    """短期记忆（Redis 结构的数据库备份）"""
    __tablename__ = "short_term_memories"
    
    id = Column(String(36), primary_key=True)
    session_id = Column(String(50), index=True)
    user_id = Column(String(50), index=True)
    
    message_role = Column(String(20))      # user/assistant
    message_content = Column(Text)
    
    created_at = Column(DateTime, default=datetime.utcnow)
    expires_at = Column(DateTime)          # 通常是 created_at + 1小时
    
    __table_args__ = (
        Index('idx_session_created', 'session_id', 'created_at'),
    )


class MemoryQueryLog(Base):
    """记忆检索日志（用于调试和优化）"""
    __tablename__ = "memory_query_logs"
    
    id = Column(Integer, primary_key=True)
    user_id = Column(String(50), index=True)
    query_text = Column(Text)              # 用户问题
    
    # 检索结果
    retrieved_memory_ids = Column(JSON)    # [id1, id2, ...]
    retrieval_scores = Column(JSON)        # {id1: 0.92, id2: 0.85, ...}
    retrieval_method = Column(String(50))  # hybrid/semantic/temporal
    
    # 使用效果
    was_helpful = Column(Boolean)          # 检索到的记忆是否帮助了回答
    num_tokens_saved = Column(Integer)     # 节省的 token 数
    
    created_at = Column(DateTime, default=datetime.utcnow)


class MemoryConfig(Base):
    """用户级记忆配置"""
    __tablename__ = "memory_configs"
    
    user_id = Column(String(50), primary_key=True)
    
    # TTL 配置
    episodic_ttl_days = Column(Integer, default=90)     # 情节记忆有效期
    semantic_ttl_days = Column(Integer, default=365)    # 语义记忆有效期
    procedural_ttl_days = Column(Integer, default=730)  # 程序性记忆有效期
    
    # 检索配置
    retrieval_top_k = Column(Integer, default=5)        # 默认检索条数
    retrieval_threshold = Column(Float, default=0.7)    # 相似度阈值
    
    # 遗忘曲线系数
    forgetting_curve_alpha = Column(Float, default=2.0)  # 艾宾浩斯参数
    
    # 隐私配置
    enable_memory = Column(Boolean, default=True)       # 是否启用记忆
    auto_cleanup = Column(Boolean, default=True)        # 是否自动清理
    
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
```

### Redis 短期记忆结构

```python
# 短期记忆采用 Redis 存储，保证极速访问

# 数据结构设计

# 1. 当前会话的对话历史
REDIS_KEY_CONVERSATION = f"conv:{session_id}:messages"  # List
# 结构: [
#   {"role": "user", "content": "...", "timestamp": 1234567890},
#   {"role": "assistant", "content": "...", "timestamp": 1234567891}
# ]

# 2. 会话级别的临时上下文
REDIS_KEY_SESSION_CONTEXT = f"session:{session_id}:context"  # Hash
# 结构: {
#   "current_topic": "产品推荐",
#   "user_intent": "寻找价格低于 1000 的手机",
#   "conversation_turn": 5,
#   "last_memory_update": 1234567890
# }

# 3. 当前用户的上下文（跨会话）
REDIS_KEY_USER_CONTEXT = f"user:{user_id}:context"  # Hash
# 结构: {
#   "last_visit": 1234567890,
#   "current_task": "订单跟踪",
#   "mood": "satisfied",
#   "preferred_channel": "web"
# }

# 4. 记忆缓存（加速长期记忆访问）
REDIS_KEY_MEMORY_CACHE = f"user:{user_id}:memory_cache"  # Sorted Set
# 结构: {
#   score: last_accessed_timestamp,
#   member: memory_id
# }
# 用于 LRU 驱逐策略

# TTL 设置
REDIS_TTL_CONVERSATION = 3600        # 1 小时
REDIS_TTL_SESSION_CONTEXT = 3600     # 1 小时
REDIS_TTL_USER_CONTEXT = 604800      # 7 天
REDIS_TTL_MEMORY_CACHE = 86400       # 24 小时（被动过期）
```

---

## 三种记忆类型

### 1. 情节记忆 (Episodic Memory)

**定义**：发生在特定时间和地点的具体事件

**示例**：
```
事件 1：2024-04-13 10:30，用户在购物车中加入产品 X（¥999）
事件 2：2024-04-13 11:00，用户选择了"7天无理由退货"
事件 3：2024-04-15，用户收到订单确认邮件
```

**特点**：
- 绑定时间和上下文
- 可能会过时（如订单已配送）
- 个人化程度高
- 易被遗忘（需要遗忘机制）

**存储策略**：
```python
episodic_memory = {
    "user_id": "user_123",
    "memory_type": "episodic",
    "content": "在 2024-04-13 下午 2 点，用户咨询了关于产品 X 的价格和库存，最终选择了蓝色款式",
    "event_time": datetime(2024, 4, 13, 14, 0),
    "entities": {
        "product": "X",
        "color": "blue",
        "action": "purchase_inquiry"
    },
    "importance_score": 8.0,  # 购买决策事件很重要
    "ttl_days": 90  # 3 个月后可能不需要了
}
```

**检索关键字**：时间范围、实体、行为类型

---

### 2. 语义记忆 (Semantic Memory)

**定义**：关于事实、概念、规则的抽象知识

**示例**：
```
事实 1：产品 X 的价格区间是 ¥900-1200
事实 2：用户的风险承受能力是"保守型"
规则 1：该用户偏好电话沟通胜过邮件
规则 2：该企业客户的订单通常需要发票
```

**特点**：
- 脱离具体时间和事件
- 相对稳定，变化缓慢
- 高度可共享性（同类用户适用）
- 容易验证（可与数据库对比）

**存储策略**：
```python
semantic_memory = {
    "user_id": "user_123",
    "memory_type": "semantic",
    "content": "该用户是保守型投资者，偏好稳定收益而非高风险高回报；月度投资预算约为 5000 元",
    "entities": {
        "risk_profile": "conservative",
        "investment_preference": "stable_returns",
        "monthly_budget": "5000 CNY"
    },
    "category": "user_profile",  # 用于分类检索
    "importance_score": 9.0,  # 用户基本信息很重要
    "ttl_days": 365,  # 1 年有效期，除非用户更新
    "last_verified": datetime.utcnow(),  # 最后验证时间
    "confidence": 0.95  # 信息可信度
}
```

**检索关键字**：分类、实体属性、知识领域

---

### 3. 程序性记忆 (Procedural Memory)

**定义**：关于如何做某事、系统规则、决策策略

**示例**：
```
规则 1：该用户喜欢周一早上收到报告
规则 2：针对该企业客户，订单超过 10 万元需要人工审核
规则 3：该用户通常在下午 3 点之后才查看信息
```

**特点**：
- 面向行为和决策
- 系统级别，可能影响多个交互
- 难以显式表达，但容易通过行为推断
- 通常不会过时（除非业务规则改变）

**存储策略**：
```python
procedural_memory = {
    "user_id": "user_123",
    "memory_type": "procedural",
    "content": "该用户偏好通过 API 集成而非手动操作；建议所有报告都直接推送到其 Slack 频道 #reporting",
    "decision_rule": {
        "condition": "send_daily_report",
        "action": "push_to_slack_channel",
        "parameters": {"channel": "#reporting", "time": "09:00"}
    },
    "category": "integration_preference",
    "importance_score": 7.0,
    "ttl_days": 730,  # 2 年有效期
    "success_rate": 0.98  # 这个规则的成功率
}
```

**检索关键字**：决策条件、动作类型、系统集成

---

### 三种记忆的对比表

| 维度 | 情节记忆 | 语义记忆 | 程序性记忆 |
|------|--------|--------|----------|
| **时间** | 特定时间 | 无时间 | 无时间 |
| **变化** | 频繁变化 | 缓慢变化 | 很少变化 |
| **个性化** | 高 | 中 | 中 |
| **可共享性** | 低 | 中 | 高 |
| **典型 TTL** | 3 个月 | 1 年 | 2 年 |
| **遗忘速度** | 快 | 中等 | 慢 |
| **检索频率** | 高 | 高 | 中 |
| **验证需求** | 低 | 高 | 中 |

---

## 记忆定义与提取

### Step 1.1：定义哪些内容值得记忆

不是所有对话内容都应该被记忆，需要精准过滤。

```python
# backend/services/memory/memory_extractor.py

from enum import Enum
from typing import List, Dict, Optional
import logging

logger = logging.getLogger(__name__)


class MemoryWorthiness(Enum):
    """记忆价值评估"""
    HIGH = 3      # 必须保存
    MEDIUM = 2    # 可以保存
    LOW = 1       # 不值得保存
    SKIP = 0      # 跳过


class MemoryValueChecker:
    """
    检查内容是否值得被记忆
    
    规则：
    1. 用户的明确表达 > 推断
    2. 关键信息 > 闲聊
    3. 决策和行为 > 询问
    """
    
    KEYWORDS_EPISODIC = [
        # 购买/订单
        "购买", "下单", "支付", "退货", "发货",
        # 时间敏感
        "今天", "本周", "下周", "这个月", "明年",
        # 决策
        "决定", "选择", "确定", "同意",
    ]
    
    KEYWORDS_SEMANTIC = [
        # 个人信息
        "公司规模", "行业", "成立时间", "注册地",
        # 偏好
        "喜欢", "偏好", "倾向", "讨厌", "不想",
        # 能力/限制
        "预算", "费用", "成本", "能力", "限制",
    ]
    
    KEYWORDS_PROCEDURAL = [
        # 流程/规则
        "流程", "步骤", "规则", "通常", "一般来说",
        # 习惯/偏好
        "习惯", "总是", "从不", "倾向于", "方式",
    ]
    
    def __init__(self):
        self.low_value_patterns = [
            "天气",
            "感觉",
            "最近怎么样",
            "你好",
            "谢谢",
            "再见",
        ]
    
    async def assess_memory_worthiness(
        self,
        content: str,
        conversation_context: Dict
    ) -> List[Dict]:
        """
        评估一条消息中的记忆价值
        
        返回：[
            {
                "content": "提取的记忆片段",
                "memory_type": "episodic/semantic/procedural",
                "worthiness": MemoryWorthiness.HIGH,
                "reason": "用户明确表达了购买决策"
            }
        ]
        """
        
        memory_candidates = []
        
        # 1. 排除明显低价值内容
        if self._is_low_value(content):
            return memory_candidates
        
        # 2. 检查是否包含关键信息
        episodic_signals = self._check_episodic(content)
        semantic_signals = self._check_semantic(content)
        procedural_signals = self._check_procedural(content)
        
        # 3. 提取信息片段
        if episodic_signals:
            memory_candidates.append({
                "content": content,
                "memory_type": "episodic",
                "worthiness": self._rate_episodic(episodic_signals),
                "signals": episodic_signals,
                "reason": "检测到时间敏感的事件或决策"
            })
        
        if semantic_signals:
            memory_candidates.append({
                "content": content,
                "memory_type": "semantic",
                "worthiness": self._rate_semantic(semantic_signals),
                "signals": semantic_signals,
                "reason": "检测到用户信息或约束条件"
            })
        
        if procedural_signals:
            memory_candidates.append({
                "content": content,
                "memory_type": "procedural",
                "worthiness": self._rate_procedural(procedural_signals),
                "signals": procedural_signals,
                "reason": "检测到用户行为习惯或流程规则"
            })
        
        # 4. 过滤低价值内容
        worthwhile = [
            m for m in memory_candidates
            if m["worthiness"].value >= MemoryWorthiness.MEDIUM.value
        ]
        
        logger.info(f"Identified {len(worthwhile)} worthwhile memories from content")
        return worthwhile
    
    def _is_low_value(self, content: str) -> bool:
        """检查是否明显不值得记忆"""
        content_lower = content.lower()
        for pattern in self.low_value_patterns:
            if pattern in content_lower:
                # 但要小心：搜索"成本"时也会匹配"天气成本"
                # 所以这里只是初步过滤，更精细的判断由 LLM 完成
                if pattern in ["天气", "感觉", "最近怎么样", "你好"]:
                    return True
        return False
    
    def _check_episodic(self, content: str) -> List[str]:
        """检查情节记忆信号"""
        signals = []
        content_lower = content.lower()
        for keyword in self.KEYWORDS_EPISODIC:
            if keyword in content_lower:
                signals.append(keyword)
        return signals
    
    def _check_semantic(self, content: str) -> List[str]:
        """检查语义记忆信号"""
        signals = []
        content_lower = content.lower()
        for keyword in self.KEYWORDS_SEMANTIC:
            if keyword in content_lower:
                signals.append(keyword)
        return signals
    
    def _check_procedural(self, content: str) -> List[str]:
        """检查程序性记忆信号"""
        signals = []
        content_lower = content.lower()
        for keyword in self.KEYWORDS_PROCEDURAL:
            if keyword in content_lower:
                signals.append(keyword)
        return signals
    
    def _rate_episodic(self, signals: List[str]) -> MemoryWorthiness:
        """评分：情节记忆值得记忆吗"""
        if len(signals) >= 2:
            return MemoryWorthiness.HIGH  # "今天购买了产品"
        elif len(signals) == 1:
            return MemoryWorthiness.MEDIUM
        return MemoryWorthiness.LOW
    
    def _rate_semantic(self, signals: List[str]) -> MemoryWorthiness:
        """评分：语义记忆值得记忆吗"""
        critical_signals = ["公司规模", "行业", "预算", "成本"]
        if any(s in critical_signals for s in signals):
            return MemoryWorthiness.HIGH  # "预算上限 10 万元"
        elif len(signals) >= 2:
            return MemoryWorthiness.MEDIUM
        return MemoryWorthiness.LOW
    
    def _rate_procedural(self, signals: List[str]) -> MemoryWorthiness:
        """评分：程序性记忆值得记忆吗"""
        if any("总是" in s or "从不" in s for s in signals):
            return MemoryWorthiness.HIGH  # 用户的强烈偏好
        elif len(signals) >= 2:
            return MemoryWorthiness.MEDIUM
        return MemoryWorthiness.LOW
```

### Step 1.2：使用 LLM 精准提取记忆

```python
# backend/services/memory/memory_extraction_llm.py

class MemoryExtractionLLM:
    """
    使用 LLM 从对话中精准提取记忆
    """
    
    def __init__(self, llm_client: AsyncOpenAI):
        self.client = llm_client
    
    async def extract_memories(
        self,
        user_message: str,
        assistant_response: str,
        conversation_history: List[Dict],
        user_id: str
    ) -> List[Dict]:
        """
        从一轮对话中提取所有值得记忆的信息
        
        返回示例：
        [
            {
                "content": "用户在金融行业，公司规模约 500 人，2023 年成立",
                "memory_type": "semantic",
                "importance": 9,
                "entities": {"industry": "finance", "company_size": "500", "founded": "2023"}
            },
            {
                "content": "用户决定使用年付费方案，月度支付转换为年度一次性支付",
                "memory_type": "episodic",
                "importance": 8,
                "entities": {"action": "billing_change", "old": "monthly", "new": "yearly"}
            },
            {
                "content": "用户偏好通过 API 集成而非 Web UI 操作",
                "memory_type": "procedural",
                "importance": 7,
                "entities": {"preference": "api", "reason": "prefer_automation"}
            }
        ]
        """
        
        system_prompt = """
你是一个记忆提取专家。你的工作是从用户和助手的对话中，
提取那些值得长期记忆的信息。

## 记忆提取指南

### 1. 情节记忆 (发生了什么事件)
- 用户的购买决策、订单、支付
- 用户明确表达的选择和确定
- 发生在特定时间的关键事件
- 示例：用户决定购买年费版本、用户退货了产品 X

### 2. 语义记忆 (用户是谁、有什么约束)
- 用户的公司信息（行业、规模、成立时间）
- 用户的个人/企业信息（岗位、职责、地理位置）
- 用户的目标和偏好（风险偏好、产品偏好、沟通方式）
- 用户的约束条件（预算、时间、技术能力）
- 示例：用户是保守型投资者，月度预算 5000 元

### 3. 程序性记忆 (用户如何做事)
- 用户的工作流程和习惯
- 用户的沟通偏好（邮件、电话、Slack）
- 用户的决策规则（什么条件下会怎么做）
- 系统集成偏好（API、Webhook、WebUI）
- 示例：用户偏好周一早上收到报告、通常在下午 3 点后查看信息

## 评估标准

DO EXTRACT（必须提取）：
✅ 用户明确表达的意图和决策
✅ 影响后续服务的关键信息
✅ 用户的强烈偏好（"我讨厌电话", "我总是...）
✅ 可以多次复用的知识

DO NOT EXTRACT（不要提取）：
❌ 闲聊和问候 ("你好", "再见", "谢谢")
❌ 显而易见的事实（"我是用户", "这是一个对话"）
❌ 临时性信息（"我现在很忙", "今天天气不错"）
❌ 用户的疑问（只有当用户给出答案时才提取）

## 输出格式

返回 JSON 数组，每个对象代表一条应该被记忆的信息：

{
    "content": "明确、完整的记忆内容（用户能理解）",
    "memory_type": "episodic|semantic|procedural",
    "importance": 1-10（数字），
    "confidence": 0.0-1.0,
    "entities": {提取的关键实体},
    "source_quote": "来自对话的直接引用"
}
"""
        
        user_prompt = f"""
提取以下对话中值得记忆的信息。

## 最近的对话历史（上下文）
{self._format_conversation_history(conversation_history[-5:])}

## 当前轮次

用户消息：
{user_message}

助手回复：
{assistant_response}

---

请提取所有值得记忆的信息，返回 JSON 数组。
如果没有值得记忆的信息，返回 []。
"""
        
        response = await self.client.chat.completions.create(
            model="gpt-4",
            messages=[
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt}
            ],
            temperature=0.3,  # 降低温度，提高一致性
            response_format={"type": "json_object"}
        )
        
        try:
            extracted = json.loads(response.choices[0].message.content)
            memories = extracted.get("memories", [])
            
            # 验证和清理
            validated_memories = []
            for mem in memories:
                if self._validate_memory_extraction(mem):
                    validated_memories.append(mem)
            
            return validated_memories
        
        except json.JSONDecodeError as e:
            logger.error(f"Failed to parse LLM response: {str(e)}")
            return []
    
    def _format_conversation_history(self, history: List[Dict]) -> str:
        """格式化对话历史"""
        formatted = []
        for msg in history:
            role = msg.get("role", "unknown").upper()
            content = msg.get("content", "")
            formatted.append(f"{role}: {content}")
        return "\n".join(formatted)
    
    def _validate_memory_extraction(self, memory: Dict) -> bool:
        """验证提取的记忆是否有效"""
        required_fields = ["content", "memory_type", "importance"]
        
        # 检查必需字段
        if not all(field in memory for field in required_fields):
            return False
        
        # 检查数据类型
        if not isinstance(memory["importance"], (int, float)):
            return False
        
        if not (1 <= memory["importance"] <= 10):
            return False
        
        if memory["memory_type"] not in ["episodic", "semantic", "procedural"]:
            return False
        
        # 检查内容不为空
        if not memory.get("content", "").strip():
            return False
        
        return True
```

---

## 记忆写入与去重

### Step 2.1：语义去重（最关键）

```python
# backend/services/memory/memory_deduplication.py

import numpy as np
from sklearn.metrics.pairwise import cosine_similarity
from datetime import datetime

class MemoryDeduplicator:
    """
    记忆去重服务
    
    核心问题：
    - "我喜欢用电话"
    - "我更倾向于通过电话沟通"
    
    这两条在语义上是相同的，不应该重复存储。
    """
    
    def __init__(self, vector_db, similarity_threshold: float = 0.85):
        self.vector_db = vector_db
        self.similarity_threshold = similarity_threshold
    
    async def check_and_deduplicate(
        self,
        user_id: str,
        new_memory: Dict,
        existing_memories: List[Dict]
    ) -> Dict:
        """
        检查新记忆是否与现有记忆重复
        
        返回操作建议：
        {
            "action": "ADD|UPDATE|DELETE|NOOP",
            "reason": "描述原因",
            "related_memory_id": "如果是 UPDATE，指向被更新的记忆"
        }
        """
        
        # 0. 隐私隔离检查（很重要！）
        # 确保只与同用户的记忆比较
        existing_memories = [
            m for m in existing_memories 
            if m.get("user_id") == user_id
        ]
        
        if not existing_memories:
            return {"action": "ADD", "reason": "首条相关记忆"}
        
        # 1. 语义相似度检查（向量）
        new_embedding = new_memory.get("embedding")
        if not new_embedding:
            # 如果没有向量，先生成
            new_embedding = await self._generate_embedding(new_memory["content"])
        
        similarities = []
        for existing in existing_memories:
            existing_embedding = existing.get("embedding")
            if not existing_embedding:
                continue
            
            # 计算余弦相似度
            similarity = cosine_similarity(
                [new_embedding],
                [existing_embedding]
            )[0][0]
            
            similarities.append({
                "memory_id": existing["id"],
                "similarity": similarity,
                "content": existing["content"],
                "memory": existing
            })
        
        if not similarities:
            return {"action": "ADD", "reason": "没有可比较的现有记忆"}
        
        # 2. 找到最相似的记忆
        best_match = max(similarities, key=lambda x: x["similarity"])
        
        # 3. 相似度判断
        if best_match["similarity"] >= self.similarity_threshold:
            # 高度相似！检查内容是否有变化
            
            # 比较具体内容：是否互补或冲突
            comparison = await self._compare_memory_content(
                new_memory,
                best_match["memory"]
            )
            
            if comparison["action"] == "UPDATE":
                return {
                    "action": "UPDATE",
                    "reason": f"语义相似度 {best_match['similarity']:.2%}，新信息更新了旧信息",
                    "related_memory_id": best_match["memory_id"],
                    "comparison_details": comparison
                }
            
            elif comparison["action"] == "DELETE":
                # 新信息表明旧信息已失效
                return {
                    "action": "DELETE",
                    "reason": f"新信息表明旧信息已失效（相似度 {best_match['similarity']:.2%}）",
                    "related_memory_id": best_match["memory_id"]
                }
            
            else:  # NOOP
                return {
                    "action": "NOOP",
                    "reason": f"新信息与现有记忆一致，不需要操作（相似度 {best_match['similarity']:.2%}）",
                    "related_memory_id": best_match["memory_id"]
                }
        
        elif best_match["similarity"] >= 0.6:  # 中等相似度
            # 可能是相关但不完全相同的记忆
            # 建立关系但不去重
            return {
                "action": "ADD",
                "reason": f"新记忆与现有记忆相关（相似度 {best_match['similarity']:.2%}），建立关系",
                "related_memory_id": best_match["memory_id"],
                "relationship_type": "related"
            }
        
        else:
            # 相似度较低，独立的记忆
            return {
                "action": "ADD",
                "reason": f"新记忆与现有记忆不同（最高相似度 {best_match['similarity']:.2%}）"
            }
    
    async def _generate_embedding(self, content: str) -> np.ndarray:
        """生成文本向量"""
        response = await self.openai_client.embeddings.create(
            model="text-embedding-3-small",
            input=content
        )
        return np.array(response.data[0].embedding)
    
    async def _compare_memory_content(
        self,
        new_memory: Dict,
        existing_memory: Dict
    ) -> Dict:
        """
        深层比较两条记忆的内容
        
        使用 LLM 判断：
        - 新信息是否更新了旧信息？
        - 新信息是否与旧信息矛盾（旧信息失效）？
        - 新信息与旧信息是否一致（NOOP）？
        """
        
        comparison_prompt = f"""
比较以下两条记忆，判断它们的关系：

## 旧记忆
{existing_memory['content']}

## 新记忆
{new_memory['content']}

## 判断标准

1. UPDATE：新信息补充或精化了旧信息
   示例：旧："用户预算约 10 万" → 新："用户预算 10-15 万"
   
2. DELETE：新信息表明旧信息已失效
   示例：旧："用户喜欢产品 A" → 新："用户现在不再需要产品 A，改用产品 B"
   
3. NOOP：新信息与旧信息完全一致
   示例：旧："用户在金融行业" → 新："用户是金融行业从业者"

返回 JSON:
{
    "action": "UPDATE|DELETE|NOOP",
    "confidence": 0.0-1.0,
    "reason": "详细解释"
}
"""
        
        response = await self.openai_client.chat.completions.create(
            model="gpt-4",
            messages=[
                {"role": "system", "content": "你是专家级的比对分析师"},
                {"role": "user", "content": comparison_prompt}
            ],
            temperature=0.3,
            response_format={"type": "json_object"}
        )
        
        try:
            result = json.loads(response.choices[0].message.content)
            return result
        except:
            # 如果 LLM 失败，保守处理：假设 NOOP
            return {"action": "NOOP", "confidence": 0.5}
```

### Step 2.2：执行去重决策

```python
# backend/services/memory/memory_writer.py

class MemoryWriter:
    """
    记忆写入服务，执行 ADD/UPDATE/DELETE/NOOP 操作
    """
    
    def __init__(self, db: AsyncSession, deduplicator: MemoryDeduplicator):
        self.db = db
        self.deduplicator = deduplicator
    
    async def write_memory(
        self,
        user_id: str,
        memory_data: Dict
    ) -> Dict:
        """
        写入一条新记忆
        
        流程：
        1. 获取同用户的相关现有记忆
        2. 执行去重检查
        3. 根据决策执行操作（ADD/UPDATE/DELETE/NOOP）
        4. 建立关系图
        5. 返回操作结果
        """
        
        logger.info(f"Writing memory for user {user_id}")
        
        # 1. 获取相关的现有记忆（IMPORTANT: 必须按 user_id 过滤！）
        existing_memories = await self._get_similar_memories(
            user_id=user_id,
            new_memory=memory_data,
            limit=10  # 查询前 10 个相似的
        )
        
        # 2. 执行去重检查
        dedup_result = await self.deduplicator.check_and_deduplicate(
            user_id=user_id,
            new_memory=memory_data,
            existing_memories=existing_memories
        )
        
        action = dedup_result.get("action")
        logger.info(f"Deduplication decision: {action}")
        
        # 3. 执行操作
        if action == "ADD":
            result = await self._add_memory(user_id, memory_data)
        
        elif action == "UPDATE":
            result = await self._update_memory(
                user_id=user_id,
                memory_id=dedup_result.get("related_memory_id"),
                new_data=memory_data
            )
        
        elif action == "DELETE":
            result = await self._delete_memory(
                user_id=user_id,
                memory_id=dedup_result.get("related_memory_id")
            )
        
        else:  # NOOP
            result = {
                "action": "NOOP",
                "memory_id": dedup_result.get("related_memory_id"),
                "reason": dedup_result.get("reason")
            }
        
        return {
            "action": action,
            "memory_id": result.get("memory_id"),
            "dedup_reason": dedup_result.get("reason"),
            "timestamp": datetime.utcnow().isoformat()
        }
    
    async def _get_similar_memories(
        self,
        user_id: str,
        new_memory: Dict,
        limit: int = 10
    ) -> List[Dict]:
        """
        获取与新记忆相似的现有记忆
        
        CRITICAL: 必须先按 user_id 过滤，再做向量查询！
        """
        
        # 1. 为新记忆生成向量（如果没有）
        if "embedding" not in new_memory:
            new_memory["embedding"] = await self._generate_embedding(
                new_memory["content"]
            )
        
        # 2. 在向量数据库中查询相似记忆
        # 这里的关键是：查询时必须传入 user_id filter
        similar_results = await self.vector_db.search(
            query_embedding=new_memory["embedding"],
            filter={
                "user_id": user_id  # MUST FILTER BY USER_ID
            },
            limit=limit,
            threshold=0.5  # 返回相似度 > 0.5 的
        )
        
        # 3. 从数据库查询完整信息
        memory_ids = [r["id"] for r in similar_results]
        
        stmt = select(UserMemory).where(
            (UserMemory.id.in_(memory_ids)) &
            (UserMemory.user_id == user_id)  # 二次验证
        )
        
        result = await self.db.execute(stmt)
        memories = result.scalars().all()
        
        return [self._memory_to_dict(m) for m in memories]
    
    async def _add_memory(
        self,
        user_id: str,
        memory_data: Dict
    ) -> Dict:
        """添加新记忆"""
        
        memory = UserMemory(
            user_id=user_id,
            content=memory_data["content"],
            memory_type=memory_data["memory_type"],
            embedding=memory_data.get("embedding"),
            importance_score=memory_data.get("importance", 5.0),
            strength=1.0,  # 新记忆初始强度最高
            metadata=memory_data.get("metadata", {})
        )
        
        self.db.add(memory)
        await self.db.commit()
        
        logger.info(f"Added memory {memory.id} for user {user_id}")
        
        return {"memory_id": memory.id, "action": "ADD"}
    
    async def _update_memory(
        self,
        user_id: str,
        memory_id: str,
        new_data: Dict
    ) -> Dict:
        """更新现有记忆"""
        
        stmt = select(UserMemory).where(
            (UserMemory.id == memory_id) &
            (UserMemory.user_id == user_id)  # 隐私检查
        )
        
        result = await self.db.execute(stmt)
        memory = result.scalar_one_or_none()
        
        if not memory:
            raise ValueError(f"Memory {memory_id} not found for user {user_id}")
        
        # 更新字段
        memory.content = new_data.get("content", memory.content)
        memory.embedding = new_data.get("embedding", memory.embedding)
        memory.importance_score = new_data.get("importance", memory.importance_score)
        memory.updated_at = datetime.utcnow()
        memory.strength = min(memory.strength + 0.1, 1.0)  # 强度微增
        
        await self.db.commit()
        
        logger.info(f"Updated memory {memory_id} for user {user_id}")
        
        return {"memory_id": memory_id, "action": "UPDATE"}
    
    async def _delete_memory(
        self,
        user_id: str,
        memory_id: str
    ) -> Dict:
        """删除记忆"""
        
        stmt = select(UserMemory).where(
            (UserMemory.id == memory_id) &
            (UserMemory.user_id == user_id)
        )
        
        result = await self.db.execute(stmt)
        memory = result.scalar_one_or_none()
        
        if memory:
            await self.db.delete(memory)
            await self.db.commit()
            logger.info(f"Deleted memory {memory_id} for user {user_id}")
        
        return {"memory_id": memory_id, "action": "DELETE"}
```

---

## 记忆管理与清理

### TTL 与过期管理

```python
# backend/services/memory/memory_ttl_manager.py

from datetime import datetime, timedelta
from typing import List
import asyncio

class MemoryTTLManager:
    """
    记忆生命周期管理
    
    规则：
    - 情节记忆：90 天
    - 语义记忆：365 天
    - 程序性记忆：730 天
    
    但也可根据用户配置调整。
    """
    
    TTL_DEFAULTS = {
        "episodic": 90,      # 天
        "semantic": 365,
        "procedural": 730,
    }
    
    def __init__(self, db: AsyncSession):
        self.db = db
    
    async def auto_cleanup(self):
        """
        定期清理过期的记忆
        建议设置为每天凌晨 2 点运行一次
        """
        
        logger.info("Starting memory TTL cleanup...")
        
        # 1. 查询所有过期的记忆
        expired_memories = await self._get_expired_memories()
        logger.info(f"Found {len(expired_memories)} expired memories")
        
        # 2. 根据类型处理
        for memory in expired_memories:
            # 不是直接删除，而是先标记为"过期"
            # 这样可以在 7 天后才真正删除（允许用户恢复）
            
            memory.expires_at = datetime.utcnow() + timedelta(days=7)
            memory.is_deleted = True
            memory.deletion_reason = "auto_expired_by_ttl"
        
        await self.db.commit()
        logger.info(f"Marked {len(expired_memories)} memories as deleted")
        
        # 3. 删除"已标记删除 7 天"的记忆
        really_old_deleted = await self._get_permanently_deleted_memories()
        for memory in really_old_deleted:
            await self.db.delete(memory)
        
        await self.db.commit()
        logger.info(f"Permanently deleted {len(really_old_deleted)} memories")
    
    async def _get_expired_memories(self) -> List[UserMemory]:
        """获取所有过期但未标记删除的记忆"""
        
        stmt = select(UserMemory).where(
            (UserMemory.expires_at.isnot(None)) &
            (UserMemory.expires_at < datetime.utcnow()) &
            (UserMemory.is_deleted == False)
        )
        
        result = await self.db.execute(stmt)
        return result.scalars().all()
    
    async def _get_permanently_deleted_memories(self) -> List[UserMemory]:
        """获取应该被永久删除的记忆"""
        
        cutoff_date = datetime.utcnow() - timedelta(days=7)
        
        stmt = select(UserMemory).where(
            (UserMemory.is_deleted == True) &
            (UserMemory.deletion_marked_at < cutoff_date)
        )
        
        result = await self.db.execute(stmt)
        return result.scalars().all()
    
    async def set_custom_ttl(
        self,
        user_id: str,
        memory_type: str,
        ttl_days: int
    ):
        """
        用户可以自定义 TTL
        例如：用户可能不想 90 天后删除购买历史
        """
        
        config = await self._get_user_config(user_id)
        
        if memory_type == "episodic":
            config.episodic_ttl_days = ttl_days
        elif memory_type == "semantic":
            config.semantic_ttl_days = ttl_days
        elif memory_type == "procedural":
            config.procedural_ttl_days = ttl_days
        
        await self.db.commit()
    
    def calculate_expiry_date(
        self,
        memory_type: str,
        user_id: str,
        created_at: datetime
    ) -> datetime:
        """
        计算记忆的过期日期
        
        考虑：
        1. 记忆类型的默认 TTL
        2. 用户的自定义配置
        3. 记忆的重要性（重要记忆可能永不过期）
        """
        
        # 超级重要的记忆（importance_score >= 9）可以永不过期
        # 这里需要传入 importance_score 参数
        
        # 获取 TTL（天数）
        ttl_days = self.TTL_DEFAULTS[memory_type]
        
        # 可以后续扩展：检查用户配置覆盖
        
        expiry_date = created_at + timedelta(days=ttl_days)
        
        return expiry_date
```

---

## 混合检索算法

### Step 3.1：多维度混合检索公式

```python
# backend/services/memory/memory_retrieval.py

import numpy as np
from datetime import datetime, timedelta

class MemoryRetriever:
    """
    混合检索算法
    
    公式：
    composite_score = 
        0.5 * semantic_similarity +
        0.3 * temporal_relevance +
        0.2 * importance_weight
    
    其中：
    - semantic_similarity: 向量相似度 (0-1)
    - temporal_relevance: 时间相关性 (0-1)
    - importance_weight: 重要性权重 (0-1)
    """
    
    def __init__(
        self,
        db: AsyncSession,
        vector_db,
        semantic_weight: float = 0.5,
        temporal_weight: float = 0.3,
        importance_weight: float = 0.2
    ):
        self.db = db
        self.vector_db = vector_db
        self.semantic_weight = semantic_weight
        self.temporal_weight = temporal_weight
        self.importance_weight = importance_weight
    
    async def retrieve_memories(
        self,
        user_id: str,
        query_text: str,
        top_k: int = 5,
        memory_types: List[str] = None
    ) -> List[Dict]:
        """
        检索与查询最相关的记忆
        
        CRITICAL: 必须先按 user_id 过滤！
        
        Args:
            user_id: 用户 ID（隐私隔离）
            query_text: 用户的问题或需求
            top_k: 返回前 K 条记忆（根据上下文窗口动态调整）
            memory_types: 过滤特定类型的记忆
        
        Returns:
            [
                {
                    "memory_id": "...",
                    "content": "...",
                    "memory_type": "...",
                    "composite_score": 0.89,
                    "retrieved_at": "2024-04-13T10:30:00Z",
                    "last_accessed": "2024-04-13T09:00:00Z"
                }
            ]
        """
        
        # 1. 将查询转换为向量
        query_embedding = await self._generate_embedding(query_text)
        
        # 2. 向量相似度检索（必须按 user_id 过滤）
        semantic_scores = await self._semantic_search(
            user_id=user_id,
            query_embedding=query_embedding,
            limit=top_k * 2,  # 先检索更多，后续再过滤
            memory_types=memory_types
        )
        
        if not semantic_scores:
            logger.warning(f"No semantic matches found for user {user_id}")
            return []
        
        # 3. 为每条记忆计算综合评分
        composite_results = []
        for result in semantic_scores:
            memory_id = result["memory_id"]
            semantic_score = result["similarity"]
            
            # 获取记忆的完整信息
            memory = await self._get_memory_by_id(user_id, memory_id)
            if not memory:
                continue
            
            # 计算时间相关性
            temporal_score = self._calculate_temporal_relevance(
                created_at=memory["created_at"],
                last_accessed=memory.get("last_accessed_at"),
                query_context="real_time"  # 可以根据查询类型调整
            )
            
            # 获取重要性权重
            importance_normalized = min(memory["importance_score"] / 10.0, 1.0)
            
            # 计算综合评分
            composite_score = (
                self.semantic_weight * semantic_score +
                self.temporal_weight * temporal_score +
                self.importance_weight * importance_normalized
            )
            
            # 计算 strength decay（记忆强度衰减）
            strength_decay = memory.get("strength", 1.0)
            final_score = composite_score * strength_decay
            
            composite_results.append({
                "memory_id": memory_id,
                "content": memory["content"],
                "memory_type": memory["memory_type"],
                "composite_score": final_score,
                "components": {
                    "semantic": semantic_score,
                    "temporal": temporal_score,
                    "importance": importance_normalized
                },
                "strength": strength_decay,
                "retrieved_at": datetime.utcnow().isoformat(),
                "last_accessed": memory.get("last_accessed_at"),
                "created_at": memory["created_at"].isoformat()
            })
        
        # 4. 按综合评分排序
        composite_results.sort(key=lambda x: x["composite_score"], reverse=True)
        
        # 5. 返回前 K 条
        retrieved = composite_results[:top_k]
        
        # 6. 记录检索日志
        await self._log_retrieval(
            user_id=user_id,
            query_text=query_text,
            retrieved_ids=[r["memory_id"] for r in retrieved],
            scores=[(r["memory_id"], r["composite_score"]) for r in retrieved]
        )
        
        return retrieved
    
    async def _semantic_search(
        self,
        user_id: str,
        query_embedding: np.ndarray,
        limit: int = 10,
        memory_types: List[str] = None
    ) -> List[Dict]:
        """
        语义向量相似度搜索
        
        CRITICAL: 必须按 user_id 过滤！
        """
        
        # 构建过滤条件
        filters = {"user_id": user_id}
        
        if memory_types:
            filters["memory_type"] = {"$in": memory_types}
        
        # 查询向量数据库
        results = await self.vector_db.search(
            query_embedding=query_embedding,
            filter=filters,
            limit=limit,
            threshold=0.5  # 只返回相似度 > 0.5 的
        )
        
        return [
            {
                "memory_id": r["id"],
                "similarity": r["score"]
            }
            for r in results
        ]
    
    def _calculate_temporal_relevance(
        self,
        created_at: datetime,
        last_accessed: Optional[datetime],
        query_context: str
    ) -> float:
        """
        计算时间相关性
        
        规则：
        - 最近创建的记忆更相关（指数衰减）
        - 最近被访问的记忆更强化（复习效应）
        - 但对于"历史事件"查询，则相反
        
        返回值：0-1
        """
        
        now = datetime.utcnow()
        age_days = (now - created_at).days
        
        # 1. 基础时间衰减（指数）
        # 公式：exp(-λ * t)，其中 λ 是衰减系数
        decay_coefficient = 0.01  # 每天衰减 1%
        temporal_score = np.exp(-decay_coefficient * age_days)
        
        # 2. 访问回强效应
        # 如果最近被访问过，增加权重
        if last_accessed:
            days_since_access = (now - last_accessed).days
            access_boost = 0.3 * np.exp(-0.05 * days_since_access)
            temporal_score = min(temporal_score + access_boost, 1.0)
        
        return float(temporal_score)
    
    async def _get_memory_by_id(
        self,
        user_id: str,
        memory_id: str
    ) -> Optional[Dict]:
        """
        获取记忆详情
        
        CRITICAL: 验证 user_id 匹配
        """
        
        stmt = select(UserMemory).where(
            (UserMemory.id == memory_id) &
            (UserMemory.user_id == user_id)  # MUST VERIFY
        )
        
        result = await self.db.execute(stmt)
        memory = result.scalar_one_or_none()
        
        if not memory:
            return None
        
        return {
            "id": memory.id,
            "content": memory.content,
            "memory_type": memory.memory_type,
            "importance_score": memory.importance_score,
            "strength": memory.strength,
            "created_at": memory.created_at,
            "last_accessed_at": memory.last_accessed_at,
            "access_count": memory.access_count
        }
    
    async def _log_retrieval(
        self,
        user_id: str,
        query_text: str,
        retrieved_ids: List[str],
        scores: List[tuple]
    ):
        """记录检索操作"""
        
        log = MemoryQueryLog(
            user_id=user_id,
            query_text=query_text,
            retrieved_memory_ids=retrieved_ids,
            retrieval_scores={mid: float(score) for mid, score in scores},
            retrieval_method="hybrid"
        )
        
        self.db.add(log)
        await self.db.commit()
```

### Step 3.2：根据上下文窗口动态调整 top_k

```python
class DynamicContextWindowManager:
    """
    根据 Prompt 长度动态调整检索数量
    
    原理：
    - 上下文窗口固定（如 8K 或 128K）
    - Prompt 系统指令、当前问题占用一部分
    - 剩余空间用于记忆注入
    
    如果剩余空间有限，就减少记忆注入数量
    如果问题复杂，可能需要更多记忆背景
    """
    
    def __init__(
        self,
        context_window_size: int = 8192,  # 默认 GPT-4 8K
        system_prompt_tokens: int = 1000,
        min_tokens_for_response: int = 500,
        avg_tokens_per_memory: int = 150
    ):
        self.context_window_size = context_window_size
        self.system_prompt_tokens = system_prompt_tokens
        self.min_tokens_for_response = min_tokens_for_response
        self.avg_tokens_per_memory = avg_tokens_per_memory
    
    def calculate_optimal_top_k(
        self,
        user_message: str,
        conversation_history: List[Dict],
        system_prompt: str
    ) -> int:
        """
        计算最优的记忆检索数量
        
        逻辑：
        1. 估算已占用的 token 数
        2. 计算可用于记忆的空间
        3. 根据问题复杂度调整
        """
        
        # 1. 估算已占用的 token 数
        system_tokens = self._estimate_tokens(system_prompt)
        history_tokens = sum(
            self._estimate_tokens(msg["content"]) 
            for msg in conversation_history[-5:]  # 只计算最近 5 轮
        )
        user_message_tokens = self._estimate_tokens(user_message)
        
        used_tokens = (
            system_tokens + history_tokens + user_message_tokens + 
            self.min_tokens_for_response  # 为回答预留空间
        )
        
        # 2. 计算可用于记忆的空间
        available_tokens = self.context_window_size - used_tokens
        
        if available_tokens < 300:
            # 空间紧张，最多 3 条
            base_k = 3
        elif available_tokens < 600:
            base_k = 5
        elif available_tokens < 1000:
            base_k = 7
        else:
            base_k = 8  # 最多 8 条
        
        # 3. 根据问题复杂度调整
        complexity = self._assess_query_complexity(user_message)
        
        if complexity == "simple":
            # 简单问题，减少记忆
            optimal_k = max(base_k - 2, 1)
        elif complexity == "complex":
            # 复杂问题，增加记忆
            optimal_k = min(base_k + 2, 8)
        else:
            optimal_k = base_k
        
        logger.info(
            f"Calculated optimal top_k={optimal_k} "
            f"(used_tokens={used_tokens}, available={available_tokens}, "
            f"complexity={complexity})"
        )
        
        return optimal_k
    
    def _estimate_tokens(self, text: str) -> int:
        """
        粗略估算 token 数
        
        规则：平均 1 个 token = 4 个字符
        """
        return len(text) // 4
    
    def _assess_query_complexity(self, query: str) -> str:
        """评估问题复杂度"""
        
        # 问题越长、越多连接词、数字越多 → 越复杂
        word_count = len(query.split())
        has_multiple_conditions = " 和 " in query or " 或 " in query
        has_time_range = " 到 " in query or "-" in query
        
        if word_count < 10 and not has_multiple_conditions:
            return "simple"
        elif word_count > 50 or (has_multiple_conditions and has_time_range):
            return "complex"
        else:
            return "moderate"
```

---

## 遗忘机制

### 艾宾浩斯遗忘曲线实现

```python
# backend/services/memory/memory_forgetting.py

import numpy as np
from datetime import datetime, timedelta
from sqlalchemy import update

class EbbinghausForgetCurve:
    """
    实现艾宾浩斯遗忘曲线
    
    原理：
    R = e^(-t/S)
    
    其中：
    - R: 记忆强度（0-1）
    - t: 遗忘的时间（天数）
    - S: 记忆的"稳定性"（记忆历史越长，S 越大）
    
    特别地：
    - 如果最近被使用，S 增大（复习效应）
    - 如果长期未使用，强度快速衰减
    """
    
    def __init__(self, alpha: float = 2.0):
        """
        alpha: 遗忘曲线系数（可配置）
        - alpha 越大，遗忘越快
        - 默认 2.0 基于心理学研究
        """
        self.alpha = alpha
    
    def calculate_strength(
        self,
        access_count: int,
        last_accessed_at: datetime,
        created_at: datetime,
        last_review_interval_days: int = None
    ) -> float:
        """
        计算当前的记忆强度
        
        输入：
            access_count: 被访问的次数
            last_accessed_at: 最后一次访问时间
            created_at: 创建时间
            last_review_interval_days: 最后一次复习到现在的时间间隔
        
        返回值：0-1，越高表示记忆越强
        
        示例：
            - 新创建的记忆：strength = 1.0
            - 3 天未使用：strength ≈ 0.7
            - 7 天未使用：strength ≈ 0.4
            - 30 天未使用：strength ≈ 0.05
        """
        
        now = datetime.utcnow()
        
        if last_accessed_at is None:
            last_accessed_at = created_at
        
        # 计算距上次访问的时间（天）
        if last_review_interval_days is None:
            last_review_interval_days = (now - last_accessed_at).days
        
        # 计算稳定性 S
        # 访问越多，记忆越稳定
        # S = (access_count + 1) * some_base_factor
        stability = max(1.0, np.log(access_count + 1) * 2)
        
        # 应用遗忘曲线公式
        # R = e^(-t/S * alpha)
        strength = np.exp(-last_review_interval_days / (stability * 10.0) * self.alpha)
        
        # 确保在 0-1 之间
        strength = max(0.0, min(1.0, float(strength)))
        
        return strength
    
    async def update_memory_strength(
        self,
        db: AsyncSession,
        user_id: str,
        memory_id: str,
        was_helpful: bool = True
    ):
        """
        当一条记忆被使用时，更新它的强度
        
        这是"复习效应"的实现：
        - 每次使用记忆都会"复习"它，延缓遗忘
        - 有帮助的使用效果更好
        """
        
        stmt = select(UserMemory).where(
            (UserMemory.id == memory_id) &
            (UserMemory.user_id == user_id)
        )
        
        result = await db.execute(stmt)
        memory = result.scalar_one_or_none()
        
        if not memory:
            return
        
        # 更新访问记录
        memory.access_count += 1
        memory.last_accessed_at = datetime.utcnow()
        
        # 如果有帮助，增加重要性评分
        if was_helpful:
            memory.importance_score = min(
                memory.importance_score + 0.5,
                10.0
            )
        
        # 重新计算强度
        memory.strength = self.calculate_strength(
            access_count=memory.access_count,
            last_accessed_at=memory.last_accessed_at,
            created_at=memory.created_at
        )
        
        await db.commit()
        
        logger.info(
            f"Updated memory {memory_id} strength={memory.strength:.2f} "
            f"importance={memory.importance_score:.1f}"
        )
    
    async def batch_update_strengths(
        self,
        db: AsyncSession,
        user_id: str,
        memory_ids: List[str],
        was_helpful: bool = True
    ):
        """批量更新多条记忆的强度"""
        
        for memory_id in memory_ids:
            await self.update_memory_strength(
                db=db,
                user_id=user_id,
                memory_id=memory_id,
                was_helpful=was_helpful
            )


class MemoryForgetScheduler:
    """
    定期更新所有记忆的强度
    
    不仅在被使用时更新，也在后台定期更新
    这样即使记忆没有被访问，其强度也会自然衰减
    """
    
    def __init__(self, db: AsyncSession, forget_curve: EbbinghausForgetCurve):
        self.db = db
        self.forget_curve = forget_curve
    
    async def schedule_daily_strength_update(self):
        """
        每天定时任务：更新所有记忆的强度
        
        建议在夜里 3 点运行，流量低峰
        """
        
        logger.info("Starting daily memory strength update...")
        
        # 获取所有记忆
        stmt = select(UserMemory).where(
            UserMemory.is_deleted == False
        )
        
        result = await self.db.execute(stmt)
        all_memories = result.scalars().all()
        
        for memory in all_memories:
            # 重新计算强度（基于当前时间）
            new_strength = self.forget_curve.calculate_strength(
                access_count=memory.access_count,
                last_accessed_at=memory.last_accessed_at,
                created_at=memory.created_at
            )
            
            memory.strength = new_strength
        
        await self.db.commit()
        
        logger.info(
            f"Updated strength for {len(all_memories)} memories"
        )
```

---

## Prompt 注入

### Step 4.1：格式化和注入检索到的记忆

```python
# backend/services/memory/prompt_injection.py

class MemoryPromptInjector:
    """
    将检索到的记忆注入到 Prompt 中
    
    关键原则：
    1. 按类型分组显示（语义、情节、程序性）
    2. 带上时间戳
    3. 按重要性排序
    4. 明确标记信息来源
    """
    
    def __init__(self):
        self.template_episodic = """
## 相关事件记录 (发生了什么)
{memories}
"""
        
        self.template_semantic = """
## 用户信息和背景 (用户是谁)
{memories}
"""
        
        self.template_procedural = """
## 工作流程和偏好 (用户如何做事)
{memories}
"""
    
    def build_memory_context(
        self,
        retrieved_memories: List[Dict],
        include_metadata: bool = True
    ) -> str:
        """
        构建记忆上下文
        
        输入：检索到的记忆列表
        输出：格式化的 Prompt 片段
        
        示例输出：
        ```
        ## 相关事件记录
        - (2024-04-13 14:30) 用户在购物车中加入产品 X...
          [可信度: 高, 重要性: 8/10]
        
        ## 用户信息和背景  
        - 用户是金融行业从业者，公司规模约 500 人...
          [记录于: 2024-04-10, 最近更新: 2024-04-13]
        ```
        """
        
        # 按类型分组
        by_type = {
            "episodic": [],
            "semantic": [],
            "procedural": []
        }
        
        for memory in retrieved_memories:
            memory_type = memory.get("memory_type")
            if memory_type in by_type:
                by_type[memory_type].append(memory)
        
        # 构建最终文本
        context_parts = []
        
        if by_type["episodic"]:
            episodic_text = self._format_memories(
                by_type["episodic"],
                include_metadata=include_metadata
            )
            context_parts.append(
                self.template_episodic.format(memories=episodic_text)
            )
        
        if by_type["semantic"]:
            semantic_text = self._format_memories(
                by_type["semantic"],
                include_metadata=include_metadata
            )
            context_parts.append(
                self.template_semantic.format(memories=semantic_text)
            )
        
        if by_type["procedural"]:
            procedural_text = self._format_memories(
                by_type["procedural"],
                include_metadata=include_metadata
            )
            context_parts.append(
                self.template_procedural.format(memories=procedural_text)
            )
        
        return "\n".join(context_parts)
    
    def _format_memories(
        self,
        memories: List[Dict],
        include_metadata: bool = True
    ) -> str:
        """格式化一组记忆"""
        
        formatted = []
        
        for i, memory in enumerate(memories, 1):
            # 主内容
            content = memory["content"]
            memory_id = memory.get("memory_id", "")
            
            line = f"{i}. {content}"
            
            # 可选元数据
            if include_metadata:
                metadata_parts = []
                
                # 时间信息
                created_at = memory.get("created_at", "")
                if created_at:
                    metadata_parts.append(f"记录于: {created_at}")
                
                # 重要性
                if "components" in memory:
                    composite_score = memory.get("composite_score", 0)
                    metadata_parts.append(f"相关性: {composite_score:.0%}")
                
                # 访问历史
                last_accessed = memory.get("last_accessed")
                if last_accessed:
                    metadata_parts.append(f"最后使用: {last_accessed}")
                
                if metadata_parts:
                    line += f"\n   [{', '.join(metadata_parts)}]"
            
            formatted.append(line)
        
        return "\n".join(formatted)
    
    def inject_into_system_prompt(
        self,
        base_system_prompt: str,
        memory_context: str,
        user_profile: Dict = None
    ) -> str:
        """
        将记忆注入到系统 Prompt 中
        
        返回扩展后的系统 Prompt
        """
        
        # 构建最终的系统 Prompt
        enhanced_prompt = f"""{base_system_prompt}

{"="*60}
## 用户历史信息和背景

使用以下信息更好地理解和服务用户：

{memory_context}

{"="*60}

## 注意事项
- 使用这些信息来个性化你的回答
- 考虑用户的历史决策和偏好
- 如果发现新的相关信息，记住它（系统会自动保存）
"""
        
        return enhanced_prompt
    
    def inject_short_term_memory(
        self,
        base_prompt: str,
        recent_messages: List[Dict],
        max_messages: int = 5
    ) -> str:
        """
        注入短期记忆（最近的对话）
        
        这与长期记忆不同，短期记忆是逐字逐句的对话内容
        """
        
        if not recent_messages:
            return base_prompt
        
        # 只保留最近 N 条消息
        relevant_messages = recent_messages[-max_messages:]
        
        short_term_section = "## 最近的对话（短期记忆）\n\n"
        for msg in relevant_messages:
            role = "用户" if msg["role"] == "user" else "助手"
            content = msg["content"]
            short_term_section += f"{role}: {content}\n\n"
        
        return base_prompt + "\n" + short_term_section
```

### Step 4.2：完整的 Prompt 构建

```python
class CompleteLLMPromptBuilder:
    """
    构建完整的、包含记忆的 LLM Prompt
    
    结构：
    1. 系统指令 (base system prompt)
    2. 长期记忆注入
    3. 短期记忆注入
    4. 当前用户消息
    """
    
    def __init__(
        self,
        memory_retriever: MemoryRetriever,
        memory_injector: MemoryPromptInjector,
        context_window_manager: DynamicContextWindowManager
    ):
        self.retriever = memory_retriever
        self.injector = memory_injector
        self.context_manager = context_window_manager
    
    async def build_complete_prompt(
        self,
        user_id: str,
        user_message: str,
        conversation_history: List[Dict],
        system_prompt: str
    ) -> Dict:
        """
        构建完整的 Prompt
        
        返回：
        {
            "system": "系统 Prompt（包含记忆）",
            "messages": [当前对话的 messages 列表],
            "memory_context": {
                "retrieved_memories": [...],
                "long_term_count": 5,
                "short_term_count": 3
            }
        }
        """
        
        # 1. 计算最优的记忆检索数量
        optimal_k = self.context_manager.calculate_optimal_top_k(
            user_message=user_message,
            conversation_history=conversation_history,
            system_prompt=system_prompt
        )
        
        # 2. 检索长期记忆
        retrieved_memories = await self.retriever.retrieve_memories(
            user_id=user_id,
            query_text=user_message,
            top_k=optimal_k
        )
        
        # 3. 构建长期记忆上下文
        memory_context_text = self.injector.build_memory_context(
            retrieved_memories=retrieved_memories,
            include_metadata=True
        )
        
        # 4. 注入到系统 Prompt
        enhanced_system_prompt = self.injector.inject_into_system_prompt(
            base_system_prompt=system_prompt,
            memory_context=memory_context_text
        )
        
        # 5. 构建消息列表（包含短期记忆）
        messages = [
            {"role": "system", "content": enhanced_system_prompt}
        ]
        
        # 添加最近的对话历史（短期记忆）
        # 保留最近 3-5 轮对话（可根据窗口调整）
        for msg in conversation_history[-3:]:
            messages.append({
                "role": msg["role"],
                "content": msg["content"]
            })
        
        # 添加当前消息
        messages.append({
            "role": "user",
            "content": user_message
        })
        
        return {
            "system_prompt": enhanced_system_prompt,
            "messages": messages,
            "memory_context": {
                "retrieved_memories": retrieved_memories,
                "long_term_count": len(retrieved_memories),
                "short_term_count": len([m for m in conversation_history[-3:]]),
                "optimal_top_k": optimal_k
            }
        }
```

---

## 隐私与安全

### 用户隔离验证

```python
# backend/services/memory/privacy_guard.py

class MemoryPrivacyGuard:
    """
    记忆隐私保护
    
    CRITICAL: 防止不同用户的记忆相互污染
    """
    
    @staticmethod
    def verify_user_access(
        memory: UserMemory,
        requesting_user_id: str
    ) -> bool:
        """
        验证用户是否有权访问某条记忆
        
        规则：
        - 只有记忆的所有者才能访问
        - 管理员可以访问（带日志）
        """
        
        if memory.user_id != requesting_user_id:
            logger.warning(
                f"Access denied: user {requesting_user_id} "
                f"tried to access memory of user {memory.user_id}"
            )
            return False
        
        return True
    
    @staticmethod
    async def sanitize_query_filters(
        user_id: str,
        query_filters: Dict
    ) -> Dict:
        """
        清理查询过滤条件，确保带上 user_id 过滤
        
        这是防止数据泄露的最后一道防线
        """
        
        # 强制添加 user_id 过滤
        query_filters["user_id"] = user_id
        
        return query_filters
    
    async def log_memory_access(
        self,
        user_id: str,
        memory_id: str,
        action: str,
        timestamp: datetime
    ):
        """记录所有记忆访问操作（审计日志）"""
        
        audit_log = MemoryAuditLog(
            user_id=user_id,
            memory_id=memory_id,
            action=action,  # read/write/delete
            timestamp=timestamp
        )
        
        # 存储到审计日志数据库
```

---

## 完整四步流程

### Define（定义）

见前面"步骤 1：定义哪些内容值得记忆"

### Write（写入）

见前面"步骤 2：记忆写入与去重"

### Manage（管理）

```python
# backend/services/memory/memory_lifecycle_manager.py

class MemoryLifecycleManager:
    """
    统一管理记忆的完整生命周期
    """
    
    def __init__(
        self,
        db: AsyncSession,
        ttl_manager: MemoryTTLManager,
        deduplicator: MemoryDeduplicator,
        writer: MemoryWriter,
        forget_curve: EbbinghausForgetCurve
    ):
        self.db = db
        self.ttl_manager = ttl_manager
        self.deduplicator = deduplicator
        self.writer = writer
        self.forget_curve = forget_curve
    
    async def full_memory_write_pipeline(
        self,
        user_id: str,
        memory_data: Dict,
        conversation_context: Dict
    ) -> Dict:
        """
        完整的记忆写入流程
        
        步骤：
        1. Define: 评估是否值得记忆
        2. Write: 提取和去重
        3. Manage: TTL 和强度管理
        4. 建立关系
        """
        
        logger.info(f"Starting memory write pipeline for user {user_id}")
        
        # Step 1: Define - 已在前面完成，这里是结果
        worthiness = memory_data.get("worthiness")
        
        if worthiness and worthiness.value < MemoryWorthiness.MEDIUM.value:
            logger.info("Memory not worthy of saving, skipping")
            return {"action": "SKIP", "reason": "Low worthiness"}
        
        # Step 2: Write - 写入和去重
        write_result = await self.writer.write_memory(
            user_id=user_id,
            memory_data=memory_data
        )
        
        memory_id = write_result.get("memory_id")
        
        # Step 3: Manage
        if write_result["action"] == "ADD":
            # 计算 TTL
            expiry_date = self.ttl_manager.calculate_expiry_date(
                memory_type=memory_data["memory_type"],
                user_id=user_id,
                created_at=datetime.utcnow()
            )
            
            # 更新记忆的过期时间
            memory = await self._get_memory(memory_id)
            memory.expires_at = expiry_date
            
            # 初始化强度
            memory.strength = 1.0
            
            await self.db.commit()
        
        # Step 4: 建立关系图
        related_ids = memory_data.get("related_memory_ids", [])
        if related_ids:
            await self._establish_relationships(
                user_id=user_id,
                source_memory_id=memory_id,
                related_memory_ids=related_ids
            )
        
        logger.info(f"Memory write pipeline completed: {write_result['action']}")
        
        return write_result
    
    async def _get_memory(self, memory_id: str) -> UserMemory:
        """获取记忆"""
        stmt = select(UserMemory).where(UserMemory.id == memory_id)
        result = await self.db.execute(stmt)
        return result.scalar_one()
    
    async def _establish_relationships(
        self,
        user_id: str,
        source_memory_id: str,
        related_memory_ids: List[str]
    ):
        """建立记忆关系"""
        for target_id in related_memory_ids:
            relationship = MemoryRelationship(
                user_id=user_id,
                source_memory_id=source_memory_id,
                target_memory_id=target_id,
                relationship_type="related",
                strength=0.7
            )
            self.db.add(relationship)
        
        await self.db.commit()
```

### Read（读取）

```python
# backend/services/memory/memory_reader.py

class MemoryReader:
    """
    记忆读取和使用流程
    
    每次对话开始时执行
    """
    
    def __init__(
        self,
        retriever: MemoryRetriever,
        injector: MemoryPromptInjector,
        forget_curve: EbbinghausForgetCurve
    ):
        self.retriever = retriever
        self.injector = injector
        self.forget_curve = forget_curve
    
    async def read_and_inject_memories(
        self,
        user_id: str,
        user_message: str,
        conversation_history: List[Dict],
        system_prompt: str,
        top_k: int = 5
    ) -> Dict:
        """
        读取和注入记忆（在每次 LLM 调用前执行）
        
        流程：
        1. 检索长期记忆
        2. 格式化和注入到 Prompt
        3. 返回增强后的 Prompt
        """
        
        # 1. 检索长期记忆
        retrieved_memories = await self.retriever.retrieve_memories(
            user_id=user_id,
            query_text=user_message,
            top_k=top_k
        )
        
        # 2. 格式化
        memory_context = self.injector.build_memory_context(
            retrieved_memories=retrieved_memories,
            include_metadata=True
        )
        
        # 3. 注入到系统 Prompt
        enhanced_prompt = self.injector.inject_into_system_prompt(
            base_system_prompt=system_prompt,
            memory_context=memory_context
        )
        
        return {
            "enhanced_system_prompt": enhanced_prompt,
            "retrieved_memories": retrieved_memories,
            "memory_count": len(retrieved_memories)
        }
    
    async def update_memory_after_response(
        self,
        user_id: str,
        used_memory_ids: List[str],
        was_helpful: bool,
        db: AsyncSession
    ):
        """
        在 LLM 生成回答后，更新被使用的记忆的强度
        
        这是"复习效应"的实现
        """
        
        for memory_id in used_memory_ids:
            # 如果这条记忆被用于生成回答，增加其强度
            await self.forget_curve.update_memory_strength(
                db=db,
                user_id=user_id,
                memory_id=memory_id,
                was_helpful=was_helpful
            )
```

---

## 系统集成

### 完整的 Agent 记忆系统 API

```python
# backend/api/agent_memory.py

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from datetime import datetime

router = APIRouter(prefix="/api/agent/memory", tags=["memory"])


class WriteMemoryRequest(BaseModel):
    content: str
    memory_type: str  # episodic/semantic/procedural
    importance: int = 5
    metadata: dict = {}


class RetrieveMemoriesRequest(BaseModel):
    query: str
    top_k: int = 5
    memory_types: list = None


@router.post("/write")
async def write_memory(
    request: WriteMemoryRequest,
    user_id: str = Depends(get_user_id),
    db: AsyncSession = Depends(get_async_db)
):
    """
    写入一条新记忆
    """
    memory_data = {
        "content": request.content,
        "memory_type": request.memory_type,
        "importance": request.importance,
        "metadata": request.metadata,
        "timestamp": datetime.utcnow()
    }
    
    lifecycle_mgr = MemoryLifecycleManager(...)
    result = await lifecycle_mgr.full_memory_write_pipeline(
        user_id=user_id,
        memory_data=memory_data,
        conversation_context={}
    )
    
    return result


@router.post("/retrieve")
async def retrieve_memories(
    request: RetrieveMemoriesRequest,
    user_id: str = Depends(get_user_id),
    db: AsyncSession = Depends(get_async_db)
):
    """
    检索记忆
    """
    retriever = MemoryRetriever(...)
    memories = await retriever.retrieve_memories(
        user_id=user_id,
        query_text=request.query,
        top_k=request.top_k,
        memory_types=request.memory_types
    )
    
    return {"memories": memories}


@router.get("/analytics")
async def get_memory_analytics(
    user_id: str = Depends(get_user_id),
    db: AsyncSession = Depends(get_async_db)
):
    """
    获取用户的记忆分析数据
    """
    stmt = select(UserMemory).where(UserMemory.user_id == user_id)
    result = await db.execute(stmt)
    memories = result.scalars().all()
    
    return {
        "total_memories": len(memories),
        "by_type": {
            "episodic": len([m for m in memories if m.memory_type == "episodic"]),
            "semantic": len([m for m in memories if m.memory_type == "semantic"]),
            "procedural": len([m for m in memories if m.memory_type == "procedural"]),
        },
        "average_strength": np.mean([m.strength for m in memories]),
        "oldest_memory": min([m.created_at for m in memories]),
        "newest_memory": max([m.created_at for m in memories])
    }
```

### 与 NL2SQL 的集成

```python
# backend/agent/skills/nl2sql_with_memory.py

class NL2SQLWithMemory:
    """
    集成了记忆系统的 NL2SQL 技能
    """
    
    def __init__(
        self,
        memory_reader: MemoryReader,
        memory_lifecycle_mgr: MemoryLifecycleManager,
        nl2sql_skill: NL2SQLSkill
    ):
        self.memory_reader = memory_reader
        self.lifecycle_mgr = memory_lifecycle_mgr
        self.nl2sql_skill = nl2sql_skill
    
    async def generate_sql_with_memory(
        self,
        user_id: str,
        user_question: str,
        conversation_history: List[Dict],
        db: AsyncSession
    ) -> str:
        """
        生成 SQL，并集成记忆系统
        
        完整流程：
        1. 读取用户的长期记忆
        2. 注入到 Prompt
        3. 调用 LLM 生成 SQL
        4. 更新被使用的记忆强度
        5. 保存新的记忆
        """
        
        # Step 1: 读取长期记忆
        memory_context = await self.memory_reader.read_and_inject_memories(
            user_id=user_id,
            user_message=user_question,
            conversation_history=conversation_history,
            system_prompt=self.nl2sql_skill.system_prompt,
            top_k=5
        )
        
        # Step 2: 生成 SQL（使用增强的 Prompt）
        enhanced_system_prompt = memory_context["enhanced_system_prompt"]
        
        sql = await self.nl2sql_skill.generate_sql(
            user_question=user_question,
            system_prompt=enhanced_system_prompt
        )
        
        # Step 3: 更新被使用的记忆强度
        used_memory_ids = [m["memory_id"] for m in memory_context["retrieved_memories"]]
        await self.memory_reader.update_memory_after_response(
            user_id=user_id,
            used_memory_ids=used_memory_ids,
            was_helpful=True,  # 假设 LLM 成功生成了 SQL
            db=db
        )
        
        # Step 4: 保存新的记忆（用户问题和相关信息）
        # 例如：如果用户问了新的表或字段，可以记住
        
        return sql
```

---

## 部署清单

创建 `AGENT_MEMORY_DEPLOYMENT.md`：

```markdown
# Agent 记忆系统部署步骤

## 第一步：数据库准备 (1-2 小时)

### 1.1 创建数据库表
$ alembic revision --autogenerate -m "Add memory tables"
$ alembic upgrade head

### 1.2 创建向量存储
- 选择向量数据库：Milvus / Pinecone / Weaviate
- 创建索引，维度 1536（OpenAI embedding）
- 配置过滤字段：user_id, memory_type, created_at

### 1.3 Redis 配置
- 设置 Redis 容量上限：4GB
- 配置 LRU 驱逐策略
- 设置密码和访问控制

## 第二步：服务部署 (2-3 小时)

### 2.1 安装依赖
```bash
pip install sqlalchemy[asyncio] asyncpg aiomysql
pip install numpy scikit-learn
pip install redis[asyncio]
pip install openai
```

### 2.2 部署核心服务
- MemoryValueChecker
- MemoryExtractionLLM
- MemoryDeduplicator
- MemoryWriter
- MemoryRetriever
- MemoryForgetScheduler
- MemoryPromptInjector

### 2.3 启动定时任务
- 每天凌晨 2 点：TTL 清理
- 每天凌晨 3 点：强度更新
- 每周日：分析报告

## 第三步：测试验证 (1 小时)

### 3.1 单元测试
- 测试去重逻辑
- 测试检索精度
- 测试隐私隔离

### 3.2 集成测试
- 完整的四步流程
- Prompt 注入
- 遗忘机制

### 3.3 性能基准测试
- 写入速度：< 500ms
- 检索速度：< 200ms
- TTL 清理：< 5 秒（1000 条记忆）

## 第四步：上线前准备 (1 小时)

- [ ] 备份策略
- [ ] 监控告警
- [ ] 灰度发布计划
- [ ] 应急回滚方案
```

---

## 总结

本系统实现了：

✅ **三种记忆类型**：情节、语义、程序性
✅ **完整的四步流程**：Define → Write → Manage → Read
✅ **智能去重**：语义相似度 + LLM 对比
✅ **混合检索**：语义 + 时间 + 重要性
✅ **遗忘机制**：艾宾浩斯曲线
✅ **隐私保护**：用户隔离，访问控制
✅ **上下文优化**：动态 top_k，时间戳
✅ **持续学习**：复习效应，强度更新

这是真正的**企业级 Agent 记忆系统**！
