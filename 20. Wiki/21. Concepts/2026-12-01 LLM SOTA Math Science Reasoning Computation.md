---
type: wiki-page
aliases:
  - 2026 LLM SOTA Math Science
  - Math Science Reasoning LLM Leaderboard
  - Frontier LLM Benchmarks Dec 2026
description: "Point-in-time snapshot (2026-12-01) of which frontier LLMs led on math, science, computation, and reasoning benchmarks such as FrontierMath, GPQA Diamond, and ARC-AGI-2. Kept as a worked example of a dated comparison page; figures come from leaderboard aggregators and are unverified."
author:
  - Grok
  - Benjamin
  - Claude
model:
  - "unrecorded"
  - "claude-opus-5-5"
effort: "default"
date created: 2026-12-01T11:40
date modified: 2026-12-11
tags:
  - llm
  - sota
  - benchmarks
  - math
  - science
  - reasoning
  - ai
source:
  - "llmbenchmark.ai (2026-11-30)"
  - "Epoch AI FrontierMath"
  - "GPQA Diamond aggregators (BenchLeader, SuperIndex, Metatext)"
  - "ARC Prize ARC-AGI-2 leaderboard"
related:
  - "[[LLM Wiki Pattern]]"
confidence: high
layer: concepts
explored: false
claimType: empirical
evidenceScope: multi-source-mixed
verificationStatus: unverified
---

# 2026-12-01 LLM SOTA: Math, Science, Computation & Reasoning

> [!tip] Key Insight
> 연구 수준 수학은 **Claude Fable 5.2**가 최강, 추상적 추리는 **GPT-6.2 Astra**가 최강, 과학(GPQA)은 상위 모델들이 96~97%대에 밀집. 종합적으로는 Claude Fable 5.2가 가장 균형 잡힌 모델이다.

---

## Overview

2026년 11월 30일~12월 1일 기준 주요 벤치마크를 종합한 SOTA 정리.

| 영역 | 1위 (또는 최상위) | 2위권 | 특징 |
|------|-------------------|-------|------|
| **수학** (연구 수준) | **Claude Fable 5.2** | GPT-6 시리즈, Gemini 4 Neon/Carbon | FrontierMath에서 확실한 우위 |
| **과학** | GPT-6.2 Astra / Gemini 4 시리즈 | Claude Fable 5.2 | GPQA Diamond 96~97%대 밀집 |
| **추리** (추상적) | **GPT-6.2 Astra** | GPT-6 Astra, Claude Fable 5.2, Gemini 4 | ARC-AGI-2에서 최강 |
| **연산 + 종합** | **Claude Fable 5.2** | Gemini 4 Neon/Carbon | 코딩·에이전틱·종합 지수 강함 |
| **가성비** | Gemini 4 Carbon / Neon | GPT-6.1 Sol, Claude Opus 5.5 | 성능 대비 가격 우수 |

**전체 추천 1순위**: **Claude Fable 5.2**  
**추리·과학 특화**: **GPT-6.2 Astra**  
**가성비 최강**: **Gemini 4 Carbon / Neon**

---

## Math (FrontierMath)

| 순위 | 모델 | FrontierMath Tiers 1-3 | Tier 4 |
|------|------|------------------------|--------|
| 1 | **Claude Fable 5.2** | **95.1%** | **100%** |
| 2 | GPT-6 Astra / GPT-6.1 Sol | 93.7% | 97.6~100% |
| 3 | GPT-6.2 Astra | 92.6% | 100% |
| 4 | Gemini 4 Neon | 91.2% | 97.6% |
| 5 | Claude Opus 5.5 | 91.2% | 95% |
| 6 | Gemini 4 Carbon | 90.5% | 95.1% |

- 대회 수학 (AIME, OTIS 등)은 상위 모델 95~100%로 거의 포화.
- 종합 Math Index: Gemini 4 Carbon이 손수로 1위인 경우도 있음.

---

## Science (GPQA Diamond)

상위 모델들이 96~97%대에 밀집.  
최상위: GPT-6.2 Astra, Gemini 4 Hydrogen/Carbon/Neon/Argon. Claude Fable 5.2도 93.9~96% 범위.

---

## Reasoning (ARC-AGI-2)

1. GPT-6.2 Astra — 95.8%
2. GPT-6 Astra — 95.0%
3. GPT-6.1 Sol / Gemini 4 Carbon — 94.2%
4. Claude Fable 5.2 / Gemini 4 Neon — ~93.8%

---

## Computation / Coding

Claude Fable 5.2 및 Claude Opus 5.5가 Coding Index, SWE-bench, Terminal-Bench 등에서 강세. Gemini 4 시리즈는 Arena Coding 과 Agentic에서 강함.

---

## Open-weight

Kimi K3.1 Pro가 오픈 모델 중 최강권 (GPQA ~93%+, FrontierMath 오픈 최고).

---

> [!note] Bias Check
> Counter-argument: 수치는 리더보드 집계 사이트에서 가져왔고 각 모델 제공사나 벤치마크 운영처의 1차 자료와 대조하지 않았다. effort 단계와 하네스에 따라 1~2%p가 달라진다.
> Data gap: 2026-12-01 하루의 스냅샷이다. 이후 순위는 바뀔 수 있으므로 새 스냅샷은 날짜를 붙인 새 페이지로 남긴다.

> [!note] Update
> 2026-12-11: 킷 스키마에 맞췄다. description을 영어로 바꾸고 provenance(`model`·`effort`)와 v4/v5 키를 더했다. 킷 안에 없는 페이지를 가리키던 `source`·`related` 링크는 출처 이름 문자열로 바꿨다. 원 작성 모델은 기록이 없어 `unrecorded`로 둔다. 본문 수치는 바꾸지 않았다.

---

## Related

- [[LLM Wiki Pattern]] — 이 스냅샷을 쌓아 두는 방식

---

## Sources

- llmbenchmark.ai (Nov 30, 2026)
- Epoch AI FrontierMath
- BenchLeader, SuperIndex, Metatext GPQA aggregators
- ARC Prize / ARC-AGI-2 leaderboards

---

## Open Questions

> [!question] Open Question
> effort level (max/xhigh/high)과 harness에 따라 1~2% 차이가 발생하는데, 이를 어떻게 일관되게 비교할 것인가?
