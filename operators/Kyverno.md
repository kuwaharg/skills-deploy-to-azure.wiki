# Kyverno

- [Kyverno](#kyverno)
  - [About](#about)
  - [Our Environment](#our-environment)
    - [Deployment](#deployment)
  - [Policies](#policies)
    - [Blocking Trivy scans](#blocking-trivy-scans)
      - [Future improvement](#future-improvement)


## About
[Kyverno](https://kyverno.io/) provides us the ability to create unified policy-as-code for Kubernetes policy management and cloud-native security and governance.

In other words, we can control and fine-tune how things work in the cluster such as which pods are allowed to run, which images are allowed to be used, etc.

## Our Environment

### Deployment
This is deployed using Flux: https://git.psu.edu/k8s/flux/v2/flux-qa/-/tree/main/infrastructure/base/controllers/kyverno?ref_type=heads


## Policies

### Blocking Trivy scans
Policies have been setup using [Kyverno](./Kyverno.md) that block crons in SWE namespaces from being scanned by Trivy during certain times of the day.

See [Trivy - Blocking Trivy scans](./Trivy.md#blocking-trivy-scans) for more details.

For example, here are the relevant repos for QA:
- https://git.psu.edu/k8s/flux/v2/flux-qa/-/tree/main/apps/base/kyverno/policies?ref_type=heads
- [Policy file for blocking Trivy scans](https://git.psu.edu/k8s/flux/v2/flux-qa/-/blob/main/apps/base/kyverno/policies/cron-scanning/policy.yaml?ref_type=heads)
- This is how it gets applied to each applicable namespace in QA: https://git.psu.edu/k8s/flux/v2/flux-qa/-/tree/main/apps/qa/kyverno/policies/cron-scanning?ref_type=heads

#### Future improvement
- v1: Have Kyverno block Trivy scan-vulnerability pods if they contain the word "cron" in it on a scheduled basis
- v2: Have Kyverno mutate/add Trivy scan exclusion labels to pods that contain the word "cron" in it on a scheduled basis

> I just thought of another way to potentially do Trivy scan blocking in a cleaner way (although it involves modification of pods). Since Trivy can exclude scanning based on labels, we can have Kyverno add labels (e.g. Trivy scan exclusion labels) to certain pods instead of having Kyverno block the scan-vulnerability report pods: https://kyverno.io/policies/other/add-labels/add-labels/.

> That might be better... So we are not clogging logs with "I can't do this right now" times alot.