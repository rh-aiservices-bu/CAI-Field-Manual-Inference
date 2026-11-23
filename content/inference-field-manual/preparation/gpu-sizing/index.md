---
title: GPU Sizing
description: Matching hardware, models, and expected performance.
weight: 50
icon: fa-solid fa-scale-balanced
---
Fundamentally, one of the biggest limiting factors in AI engagements at the moment, is access to hardware. Therefore sizing matters a lot in PoC engagements; They want to know;

- At what point is my hardware is well utilised but not overwhelmed.
- Is my model fit for their usecase.
- Is the hardware fit for the model.
- Given my model and hardware, what are some reasonable metrics I can expect?

Generally customers fall into 1 of 2 categories;

## I have X hardware, what model can I deploy?

- what model can I deploy that's best for my use case?
- What performance can I expect from that model? (i.e. TOK/s, latency, etc.)
- Finding theoretical max performance
- Is this reasonable?

## I want Y model, what hardware do I need?

- What hardware is required?
- What performance can I expect from that model? (i.e. TOK/s, latency, etc.)
- Finding theoretical max performance
- Is this reasonable?

TODO: Below questions

- This is an amalgumation of:
  - What hardware do I need for Model X
  - What model can I use with Hardware Y
  - What is appropriate for usecase Z

- Is what they're asking reasonable?
  - Can we direct them, if not?
- What are the customer's request characteristics?
  - I.e. Chatbot? RAG? Agentic?
- What is the customer's scenario?
  - I.e. Model for MaaS? Multi-tenancy? Single model deployment?
  - Do they need llm-d functionality shown and demoed?
- What are their identified SLOs, if any?
  - Can we infer any other SLOs that they may not be aware of?
