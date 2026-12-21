---
type: wiki-page
aliases:
  - Risk Management Layer
  - Trade Risk Guard
description: Independent risk check layer that validates position sizing, drawdown limits, and rule compliance before any trade execution in an agent system.
author:
  - Grok Team
date created: 2026-12-21T22:45
date modified: 2026-12-21T22:45
tags:
  - risk
  - trading
  - agent
  - risk-management
related:
  - "[[Multi-Agent Trading Architecture]]"
  - "[[Point-in-Time Data]]"
confidence: high
layer: concepts
status: active
---

# Risk Guard Pattern

> [!tip] Key Insight
> 실행 직전에 독립된 Risk Guard가 최종 승인/거부를 한다. 에이전트가 아무리 확신이 있어도 룰을 어기면 거래하지 않는다.

---

## Overview

Risk Guard는 전략 에이전트와 분리되어 동작한다. 포지션 크기, 최대 드로다운, 단일 종목 집중도, 레버리지 한도 등을 실시간으로 검사한다.

## 주요 체크 항목

- Kelly Criterion 또는 fixed fractional 사이징
- 일일/주간 최대 손실 한도
- 상관관계가 높은 포지션 동시 보유 제한
- Point-in-Time 데이터 사용 여부

## Related

- [[Multi-Agent Trading Architecture]]
- [[Fama-French Factor Model]]
