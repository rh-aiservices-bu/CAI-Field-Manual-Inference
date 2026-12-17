---
title: Tools
description: Tools for troubleshooting your model deployment.
weight: 20
icon: fa-solid fa-toolbox
---
## curl

While it may seem obvious, it bears repeating that `curl` is your best friend when it comes to debugging aspects of your model deployment.

Obviously it provides a means of testing access to the models, ensuring that your gateway or MaaS configuration works.

You can also `curl` the `Service` object from within the cluster, to completely bypass any Gateway infrastructure.

Here's an example, using the model deployed from the [GPU demo](../../demos/simple-gpu-model-rhoai/index.md).

```bash
# Spin up a test pod within the same namespace
oc run curl-test --image=registry.access.redhat.com/ubi9/ubi-minimal:latest \
                 -n inf-demo-gpu  \
                 --restart=Never \
                 -- sleep 600

oc wait --for=condition=Ready pod/curl-test -n inf-demo-gpu --timeout=60s

# Run the request from inside it
oc exec -n inf-demo-gpu curl-test -- curl -sk \
                                          https://granite-tiny-gpu-inference-pool-ip-5c1d0890.inf-demo-gpu.svc.cluster.local:8000/v1/chat/completions \
                                          -H "Content-Type: application/json" \
                                          -d '{"model": "granite-tiny-gpu", "messages": [{"role": "user", "content": "Say hello in one word."}]}' | jq .
```

## MaaSPal

Git Repository: https://github.com/rh-ai-community-plugins/maaspal 

MaaS:PAL (MaaS: Policies, Access, Limits) is a [Red Hat AI Community Plugin](https://github.com/rh-ai-community-plugins) for the OpenShift AI dashboard that tests a Models as a Service (MaaS) setup on a live cluster. It answers questions like "is my subscription’s rate limit actually enforced?" or "does my subscription reach every model it covers?". It acts through MaaS’s own user-facing APIs, the way a real user would.

This tool is particularly helpful if you have a model deployed with MaaS and want to ensure that what you've configured is actually being set. It provides a variety of functions specific to model inference such as;

- `load_test` - Sends request load to a cluster (similarly to GuideLLM)
- `gateway_overhead` - Measures the latency that the MaaS gateway adds over directly inferencing with the model.
