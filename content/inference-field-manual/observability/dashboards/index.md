---
title: Dashboards
description: Visualising metrics with Grafana and Perses.
weight: 20
icon: fa-solid fa-chart-pie
---
## Visualising Metrics

There are two main methods of visualising the metrics that are scraped and aggregated.

### Grafana

If you're using the User Workload Monitoring (UWM) method of scraping metrics from your model pods, you're likely already using some form of Grafana deployment in a separate namespace.

As with the Perses dashboards beloiw, [rhoai-community-dashboards](#rhoai-community-dashboards) provide Grafana examples, that can be deployed to your monitoring namespace.

### Perses

If you're using the COO and the RHOAI-specific monitoring stack, you have the ability to use Perses dashboards. 

These integrate directly into the OpenShift and the RHAOI consoles directly, and so don't requiring going to a different window to observe your workload metrics.

When enabling the stack, RHOAI comes with a series of out-of-the-box dashboards to gives an overview of your model deployments. These are accessed in the RHOAI console at **Observe & monitor** >  **Dashboard**.

In a CLI view, they can be viewed by running the following:

```bash
oc get PersesDashboard -n redhat-ods-monitoring
```
```
oc get PersesDashboard -n redhat-ods-monitoring
NAME                                    AGE
dashboard-0-cluster-admin               51m
dashboard-1-model                       51m
dashboard-1-model-admin                 51m
dashboard-2-llm-d-traffic-admin         65m
dashboard-3-llm-d-utilization-admin     65m
dashboard-3-maas-usage-admin            64m
dashboard-4-llm-d-performance-admin     65m
```

> [!NOTE]
> Dashboards that are suffixed with `-admin` can only be seen by the cluster-admin. 

#### Custom Dashboards

To add a dashboard to the RHOAI console, is as easy as adding the `PersesDashboard` CR to the `redhat-ods-monitoring` namespace. See the [rhoai-community-dashboards](#rhoai-community-dashboards) section, for examples of custom dashboards you can apply to your instance.

There's a couple best practices you can follow when doing this:

- Make clearing when a dashboard is custom added. 
- Arrange the custom-added dashboards _after_ the out-of-the-box ones. This can be done using the number in the `PersesDashboard` CR name, where higher is putting it later in the lineup.

Here's an [example](https://github.com/rh-aiservices-bu/rhoai-community-dashboards/blob/main/dashboards/vllm-performance-monitor/perses/vllm-performance-monitor.yaml), using `[C]` to denote that it's custom;

```
apiVersion: perses.dev/v1alpha2
kind: PersesDashboard
metadata:
  labels:
    platform.opendatahub.io/part-of: dashboard
  name: dashboard-99-vllm-performance-monitor
  namespace: redhat-ods-monitoring
spec:
  config:
    display:
      name: '[C] - vLLM Performance Monitor' 
    duration: 2d
    ...
```

And this looks like this in the console;

![image](./img/dashboard-ui.png)

## rhoai-community-dashboards

> [!WARNING]
> As the name suggests, `rhoai-community-dashboards `are **NOT** supported by Red Hat.

This is a [community-driven Git repository](https://github.com/rh-aiservices-bu/rhoai-community-dashboards) that stores and catalogs helpful custom-made dashboards, so you don't need to create your own, if the OOTB ones don't cover everything you need.

The repository is monitoring stack agnostic, so both Grafana and Perses Dashboards are represented. Further details can be found in the [repository documentation](https://rh-aiservices-bu.github.io/rhoai-community-dashboards).