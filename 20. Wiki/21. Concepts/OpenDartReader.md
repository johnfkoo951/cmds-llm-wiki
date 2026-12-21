---
type: wiki-page
aliases:
  - OpenDART Reader
  - Open Dart Reader
description: Python library that simplifies access to the Korean Financial Supervisory Service Open DART API for company info, disclosures, and financial statements.
author:
  - Grok Team
date created: 2026-12-21T22:45
date modified: 2026-12-21T22:45
tags:
  - dart
  - finance
  - python
  - data-source
  - korea
source:
  - "https://github.com/FinanceData/OpenDartReader"
related:
  - "[[DART Open API]]"
  - "[[Multi-Agent Trading Architecture]]"
  - "[[Point-in-Time Data]]"
confidence: high
layer: concepts
status: active
---

# OpenDartReader

> [!tip] Key Insight
> 금융감독원 전자공시(Open DART)를 Python에서 쉽게 호출할 수 있게 해주는 라이브러리. 투자 에이전트의 Perception Layer에 필수.

---

## Overview

OpenDartReader는 Open DART API 키만 있으면 기업 개황, 공시 목록, 재무제표(연결/개별)를 간단하게 조회할 수 있다. 종목코드(예: 005930) 또는 회사명으로 검색 가능.

## 주요 메서드

- `company(ticker)` : 기업 개황
- `list(ticker, start, end, kind)` : 공시 검색
- `finstate(ticker, year)` : 주요 계정 재무제표
- `finstate_all(ticker, year, reprt_code, fs_div)` : 전체 재무제표

## 에이전트 활용

DartClient 래퍼 클래스를 만들어 Perception → Fundamental Analyst 에이전트에 연결. Point-in-Time 처리를 위해 접수일(rcept_dt) 기준 필터링 필수.

## Related

- [[DART Open API]]
- [[Multi-Agent Trading Architecture]]
- [[Risk Guard Pattern]]
