---
type: wiki-page
aliases:
  - Trading Agent Architecture
  - Multi Agent Quant System
description: Modular LLM-based multi-agent system for investment research and trading, with Perception, Analysis, Risk Guard, and Execution layers.
author:
  - Grok Team
date created: 2026-12-21T22:45
date modified: 2026-12-21T22:45
tags:
  - trading
  - agent
  - architecture
  - quant
  - multi-agent
related:
  - "[[OpenDartReader]]"
  - "[[Risk Guard Pattern]]"
  - "[[TradingAgents Framework]]"
confidence: high
layer: concepts
status: active
---

# Multi-Agent Trading Architecture

> [!tip] Key Insight
> Perception → Researcher/Analyst Agents → Strategist → Risk Guard → Execution 의 분리된 레이어 구조가 안정적인 투자 에이전트의 핵심이다.

---

## Overview

단일 LLM이 모든 결정을 내리기보다, 역할이 분리된 에이전트들이 협업하는 구조. 각 에이전트는 특정 데이터 소스와 분석 책임을 가진다.

## 레이어

1. **Perception**: 데이터 수집 (DART, 시세, 뉴스)
2. **Analysis Agents**: Fundamental, Technical, Sentiment
3. **Synthesis / Strategist**: 최종 뷰 생성
4. **Risk Guard**: 포지션 사이즈, 드로다운, 룰 위반 체크
5. **Execution**: 브로커 API 호출

## 권장 폴더 구조

```
trading-agent/
├── data/
├── agents/
├── risk/
├── execution/
└── backtest/
```

## Related

- [[OpenDartReader]]
- [[Risk Guard Pattern]]
- [[Point-in-Time Data]]
