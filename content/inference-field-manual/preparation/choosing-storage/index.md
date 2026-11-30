---
title: Choosing storage
description: Storage options for model weights and data, e.g. PVC, S3.
weight: 40
icon: fa-solid fa-database
---

There are a few different ways you can pull and store your models weights. The major thing this will change is the load time of the model, when you first start it with vLLM.

This section will go through those various ways, explaining what they are, what they look like in the YAML, and how long they take to load a reference model (in this case [Red Hat's quantized version of Gemma-4-12b](https://huggingface.co/RedHatAI/gemma-4-12B-it-FP8-Dynamic)). The total start time is from pod scheduled --> "Application Startup Complete" in the pod logs.

## Pull at runtime 

Pulling the model image at deployment time is the easiest method and requires zero setup. 

### Modelcar Images

Modelcar images package a model's weights inside an OCI container image for easy deployment. KServe runs the modelcar as an init container in the pod and symlinks the model files into a shared volume, so the model server can read them directly. Red Hat provide Modelcar images for many different models, from the Red Hat image registry. These can be accessed through the OOTB models that are available in the Model Catalog. 

The resulting `LLMInferenceService` YAML will look like this;

```yaml
spec:
  model:
    name: redhataigemma-4-12b-it-fp8-dyn
    uri: 'oci://registry.redhat.io/rhai/modelcar-redhatai-gemma-4-12b-it-fp8-dynamic:3.0'
```

Modelcar images also benefit from the clusters' internal image registry caching the image which allows for faster redeployments.

**Total Start Time**: 8m 29s (~3m 20s pulling modelcar image)

### Direct from Huggingface

If needed, you can specify a Huggingface URL in your model deployment. This causes a "storage initializer" init container to start in your pod, whose job it is to download the model from Huggingface directly, and then share it with the model server. This method offers more flexibility that using Modelcar images, as you don't require a prebuilt image and so you aren't bounded by the images Red Hat provides.

The downside of this is that every redeployment requires the image to be pulled again, as the image exists ephemerally in the pod and isn't cached, like in a modelcar image.

```yaml
spec:
  model:
    name: gemma-4-hf
    uri: 'hf://RedHatAI/gemma-4-12B-it-FP8-Dynamic'
```
**Total Start Time**: 7m 36s (~1m 27s pulling model weights in init container)

## PVC

Storing your model weights in a PersistentVolumeClaim (PVC) circumvents the need to pull the weights at runtime entirely. This can be done preemptively to deploying the model, and the PVCs will remain until they are purposely deleted. This is arguably the best option when you are aware of the models you intend to serve, and expect to serve them over a medium or long term.

Storing the weights in a PVC allows you to mount it directly to model server container at the correct path, removing the time taken to fetch any models weights. The downside of this method is that it isn't as flexible - You need to pre-load the weights into a PVC, so you need to know which model you want to serve and in which namespace.

A [helper script](https://github.com/rh-aiservices-bu/CAI-Field-Manual-Inference/blob/main/content/inference-field-manual/preparation/choosing-storage/load-model-to-pvc.sh) has been provided that will spin up a pod in your desired namespace, and load the model weights for you.

The below command is example usage that shows how the model weights were loaded on the PVC to get the start time.

```yaml
./load-model-to-pvc.sh --model hf://RedHatAI/gemma-4-12B-it-FP8-Dynamic \
                       --token <HF_TOKEN> \
                       --namespace <NAMESPACE> \
                       --pvc-name gemma4-12b-fp8 \
                       --pvc-size 50Gi
```

Loading the model in this way took ~2m 5s.

Here's an example of how to reference the PVC in your `LLMInferenceService` object.

```yaml
spec:
  model:
    name: gemma-4-pvc
    uri: 'pvc://gemma4-12b-fp8' # Where "gemma4-12b-fp8" is the PVC name.
```

**Total Start Time**: 5m 30s (not including model loading)

## S3 (Coming Soon)



