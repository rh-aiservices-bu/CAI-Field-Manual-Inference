---
title: Model catalog
description: Using the model catalog, and what to do for models that aren't in it.
weight: 20
icon: fa-solid fa-list
---

The model catalog is a feature of Red Hat OpenShift AI that makes for easy model deployment. Each OOTB entry has its own modelcar image built and available in **registry.redhat.io**.

## In the catalog

The catalog is separated into 3 groups.

- **Red Hat AI Validated Models:** These are third-party models with performance and compatibility verified by Red Hat. These models will come with "Performance Insights", that indicate reasonable performance metrics from various hardware configurations and scenarios. 

- **Red Hat AI Models:** These are models with full support and indemnification. Currently, these only constitute the IBM Granite models. 

- **Other Models:** A broader collection of third-party, community and admin-configured / self configured models. These are not guaranteed to be viable with RHOAI. Your custom added models will also appear in this category.

## Not in the catalog

- Out of the box, not every single model that has been published to the [RedHatAI Huggingface org](https://huggingface.co/RedHatAI/models) is available. 

## Registering a model in the Model Catalog

This can be done [via the UI](https://docs.redhat.com/en/documentation/red_hat_openshift_ai_self-managed/latest/html/manage_and_govern_model_catalog_sources/add-model-catalog-source_manage-govern-model-catalog-sources) or via code, but this guide will just explain the code process.

The default namespace for the model catalog is `rhoai-model-registries`, and you can add catalog sources by adding an entry into the `model-catalog-sources` ConfigMap. Currently there are 2 source formats;

### HuggingFace Source

For example, the below is an entry pulling from the RedHatAI Huggingface Org, filtering;

- Only `gemma-4` Models or `Qwen3-0.6B-FP8-dynamic`
- Excluding the 12B set from gemma-4, and specifically `gemma-4-31B-it-speculator.eagle3`

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: model-catalog-sources
  namespace: rhoai-model-registries
data:
  sources.yaml: |
    catalogs:
        - enabled: true
          excludedModels:
            - gemma-4-12B*
            - gemma-4-31B-it-speculator.eagle3
          id: hf_example
          includedModels:
            - gemma-4*
            - Qwen3-0.6B-FP8-dynamic
          name: hf-example
          properties:
            allowedOrganization: RedHatAI
            apiKey: ""
          type: hf
```

When using this source, the model card gets imported from Huggingface.

![image](./img/hf_source.png)

### YAML Source

Alternatively you can add a model catalog source via YAML. This will add the YAML file verbatim to the ConfigMap object as a separate key, and then reference it in the `sources.yaml` key.

In this instance, we have defined a yaml file that references the Mistral-7B-Instruct-v0.3 model, from HuggingFace, only.

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: model-catalog-sources
  namespace: rhoai-model-registries
data:
  sources.yaml: |
    catalogs:
        - enabled: true
          id: yaml_example
          name: yaml-example
          properties:
            yamlCatalogPath: yaml_example.yaml
          type: yaml
  yaml_example.yaml: |
    source: Hugging Face
    models:
    - name: mistralai/Mistral-7B-Instruct-v0.3
      description: The Mistral-7B-Instruct-v0.3 Large Language Model (LLM) is an instruct fine-tuned version of the Mistral-7B-v0.3.
      readme: |-
        # Example of a README.
      provider: Mistral AI
      logo: data:image/png;base64,UklGR...etc
      license: apache-2.0
      licenseLink: https://www.apache.org/licenses/LICENSE-2.0.txt
      libraryName: transformers
      artifacts:
        - uri: https://huggingface.co/mistralai/Mistral-7B-Instruct-v0.3/resolve/main/consolidated.safetensors

```

Unlike when using a Huggingface source, you can define your own description, logo, library, etc, for each model. Below demonstrates what the above entry looks like in the UI.

![image](./img/yaml_source.png)