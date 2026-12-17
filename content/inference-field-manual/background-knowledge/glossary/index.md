---
title: Glossary
weight: 30
icon: fa-solid fa-diagram-project
---

This is a glossary for all the acronyms and words used in the guide, split into sections for easy reading. Come to here if you see a word you're not familiar with.

### Red Hat Portfolio

* **RH** - [*Red Hat*](https://www.redhat.com/en)
* **OCP** - [*OpenShift Container Platform*](https://www.redhat.com/en/technologies/cloud-computing/openshift/container-platform) - Red Hat's open source application platform for cloud-native applications, powered by Kubernetes as the container orchestrator engine.
* **RHOAI** - [*Red Hat OpenShift AI*](https://www.redhat.com/en/products/ai/openshift-ai) - An enterprise AI platform built on Red Hat OpenShift Container Platform. This refers to the full-fat operator installed on top of OpenShift.
* **RHAII** - [*Red Hat AI Inference*](https://www.redhat.com/en/products/ai/inference) - Standalone Red Hat product that provide images to enable vLLM/llm-d usage on OpenShift or other K8s platforms. Included with Red Hat OpenShift AI.
* **RHAIE** - [*Red Hat AI Enterprise*](https://www.redhat.com/en/products/ai/enterprise) - The broader Red Hat product that bundles OpenShift and OpenShift AI, for AI usage.

### Inference

* **LLM** - *Large Language Model*
* **KV-cache** - *[Key-Value cache](https://www.nvidia.com/en-gb/glossary/kv-cache/)* - A cache (typically in GPU memory) that saves previously computed key-value pairs, so they don't need to be recomputed when generating the next token.
* **vLLM** - *[virtual LLM](https://vllm.ai)* - A high-thoughput and memory-efficient inference serving engine for LLMs. This is the "model server" for LLMs deployed via either Red Hat AI Inference or Red Hat OpenShift AI.
* **[llm-d](https://www.redhat.com/en/topics/ai/what-is-llm-d)** - An open source Kubernetes-native framework that works with vLLM to speed up distributed LLM inference.
* **MaaS** - *[Models-as-a-Service](https://www.redhat.com/en/topics/ai/what-is-models-as-a-service)* - An approach to delivering AI models as shared resources between tenants. Allows multiple user/teams to use the same model to reduce GPU cost.  
* **KServe** - An open-source, Kubernetes-native platform for AI inference. This is the core-serving component for Red Hat OpenShift AI.

### Metrics

* **SLO** - *Service Level Objective* - An internal reliability or usage target (i.e. 99.9% uptime, or 90% of requests served within 30s) 
* **SLA** - *Service Level Agreement* - Like SLO, but a formal promise to customers that you will hit the target.
* **TTFT** - *Time to First Token* - The latency between sending a request to an inference endpoint, and the first token coming back.
* **TPOT** - *Time per Output Token* - This is the average decode time of a token, per request.
* **ITL** - *Inter-Token Latency* - This is the gap between consecutive streamed output tokens. 

### Other

* **K8** - [*Kubernetes*](https://www.redhat.com/en/topics/containers/what-is-kubernetes) - An open source platform for managing containerised workloads.
* **HF** - [*Huggingface*](https://www.ibm.com/think/topics/hugging-face) - A Open Source hub that provides access to models via it's hub.
* **PVC** - [*Persistent Volume Claim*](https://kubernetes.io/docs/concepts/storage/persistent-volumes/) - This is a resource in a kubernetes implementation, that allows a user or application to request storage that persists beyond the lifecycle of a pod (i.e. it's not ephemeral).
