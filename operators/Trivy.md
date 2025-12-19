# Trivy

- [Trivy](#trivy)
  - [About](#about)
  - [Our Environment](#our-environment)
    - [Deployment](#deployment)
    - [Configuration](#configuration)
      - [Disabling (for maintenance purposes)](#disabling-for-maintenance-purposes)
      - [Blocking Trivy scans](#blocking-trivy-scans)
    - [Dashboard](#dashboard)
  - [Components](#components)
  - [Dependencies](#dependencies)
  - [Repositories](#repositories)
  - [Monitoring](#monitoring)
  - [Notifications](#notifications)
  - [Useful Commands](#useful-commands)
  - [Maintenance](#maintenance)
  - [Upgrades](#upgrades)
  - [Troubleshooting](#troubleshooting)
  - [Test Plan](#test-plan)

## About
[Trivy](https://trivy.dev/) is an all-in-one open source security scanner.

Trivy can find vulnerabilities (CVE) & misconfigurations (IaC) across code repositories, binary artifacts, container images, Kubernetes clusters, and more.

## Our Environment

### Deployment
Trivy is deployed into each of our k8s cluster using the [Trivy Operator](https://github.com/aquasecurity/trivy-operator).

Compliance reports are gathered in a Grafana dashboard (see below)

### Configuration
The Trivy operator is configured in each of our clusters/environments using Flux.

For example, here are the relevant repos for QA:
- Base config: https://git.psu.edu/k8s/flux/v2/flux-qa/-/blob/main/apps/base/trivy-system/trivy-operator-hr.yaml?ref_type=heads
- QA specific config: https://git.psu.edu/k8s/flux/v2/flux-qa/-/blob/main/apps/qa/trivy-system/kustomization.yaml?ref_type=heads

#### Disabling (for maintenance purposes)
Sometimes, the Trivy operator interferes with our cluster maintenance due to it spinning up pods to scan images.

Trivy operator can be disabled by setting the replicas to 0.

Here is an example from the QA specific config:
```yaml
patch: |-
      - op: replace
        path: /spec/values/excludeNamespaces
        value: "testing"
    #   - op: replace
    #     path: /spec/values/operator/replicas
    #     value: 0
```

This needs to be uncommented to look like this:
```yaml
patch: |-
      - op: replace
        path: /spec/values/excludeNamespaces
        value: "testing"
      - op: replace
        path: /spec/values/operator/replicas
        value: 0
```

#### Blocking Trivy scans
Trivy compliance reports have a TTL that are based on the pod/image name.

This causes issues with cronjobs (and especially Argo Workflows), which have different names everytime they run and cause a new Trivy compliance report (and therefore image pull) to be occur frequently.

As a downstream effect, this causes usage costs for Harbor to skyrocket due to Harbor container images being hosted in AWS S3.

Policies have been setup using [Kyverno](./Kyverno.md) that block crons in SWE namespaces from being scanned by Trivy during certain times of the day.

### Dashboard
This dashboard summarizes Vunerability information (CVE) gathered by the Trivy Operator installed on each cluster. Scans are triggered when there is a cluster change, such as when a Pod is created, and every 24 hours.

https://grafana.psu.edu/d/myMICwK4k/trivy-operator-vulnerability-summary


## Components

## Dependencies

## Repositories

## Monitoring

## Notifications

## Useful Commands

## Maintenance

## Upgrades

## Troubleshooting

## Test Plan