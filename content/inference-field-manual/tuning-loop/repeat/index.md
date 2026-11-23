---
title: Repeat
description: Reporting results and repeating the loop until metrics stop improving or SLOs are hit.
weight: 40
icon: fa-solid fa-repeat
---
- What metrics are important to a model.
- How metrics fluctuate (i.e. Throughput VS Latency).
- How to measure metrics.
- GuideLLM for model loading.

^ Covered in [Observability]({{< ref "/inference-field-manual/observability" >}})

- What can I do to improve the output?
  - Different model? (maybe should be in Preparation)
  - Quantization?
  - Speculative Decoding
- Which knobs can I turn?
  - vLLM runtime args
  - llm-d configuration (i.e. p/d disaggregation?)
- Refinement cycle of:
  - Get baseline reading
  - Turn a knob
  - Get a new reading
  - Report
  - GOTO 2, until metrics are not improving or they hit SLOs.
