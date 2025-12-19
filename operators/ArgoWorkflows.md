# Argo Workflows
[[_TOC_]]

# About
Argo Workflows is an open source container-native workflow engine for orchestrating parallel jobs on Kubernetes. Argo Workflows is implemented as a Kubernetes CRD (Custom Resource Definition).

In our environment, it replaces vanilla Jobs and CronJobs ONLY for SWE-developed crons, with the main advantages being support for timezone and DST (daylight savings time) support.
The alternative was to manually adjust the schedules for all crons twice a year.

Although later versions of Kubernetes support timezones natively, it will still take us time to get to that version of Kubernetes. Also, Argo Workflows has some [ease-of-life features](https://github.com/argoproj/argo-workflows/tree/master/examples#table-of-contents) that are still beneficial.

## Documentation
Official Documentation:
- https://argoproj.github.io/argo-workflows/

PSU specific documentation can be found on this page, in addition to the following SWE-specific pages:
- https://psu.mediaspace.kaltura.com/media/feed-your-mind/1_0h4xjicv
- https://git.psu.edu/swe-admin/swe-site/-/wikis/argo/workflows

## Similarities and Differences between Cronjobs and Cron Workflows
In native Kubernetes crons, cronjobs spawn jobs. In other words, jobs are instances of cronjobs.
Similarly, for Argo Workflows, cron workflows spawn workflows. In other words, workflows are instances of cron workflows.

In Argo Workflows, there's now a "wait" container and "main" container. The "main" container runs the container image that you specified. It's controlled by Argo Workflows controller instead of by Kubernetes directly.

# Our Environment

## Deployment
Argo Workflows is deployed to the following clusters:
- QA
  - swe-acceptance
  - swe-develop
- Production
  - swe-production
- CT
  - Develop

Deployment is handled via the [eio-swe-cronjob](https://git.psu.edu/k8s/helm/eio-swe-cronjob) helm chart

## Access
Although you can use `kubectl`, it's highly recommended to install the [Argo CLI](https://github.com/argoproj/argo-workflows/releases).

This provides more advanced functionality and integration with Argo Workflows. For example, making output a little bit nicer.

CLI access is determined by RBAC rules.

There are also web GUIs, but they are currently intended only for service account API access.

| Environment  	| Console URL   	                        | UMGs 	|   	|   	|
|---	        |---	                                    |---	|---	|---	|
| QA   	        | https://argo.qa.k8s.psu.edu               |   	|   	|   	|
| Production  	| https://argo.k8s.psu.edu                  |     	|   	|   	|
| CT (Develop)  | https://argo.swe-ct-dev.aws.cloud.psu.edu |   	|   	|   	|

In the QA environment, OIDC is setup for regular humans to login to the GUI. You can use this to submit workflows instead of from the CLI. However, RBAC in the GUI is still a WIP.

## Components
**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

The Argo Workflow operator runs in the `argo` namespace of each cluster (that has it installed).

The two components are:
- `argo-workflows-server`
- `argo-workflows-workflow-controller`

## Dependencies
**TODO:** What services are dependent on this operator/services

## Repositories

### Helm Charts
[eio-swe-cronjob](https://git.psu.edu/k8s/helm/eio-swe-cronjob) incorporates Argo Workflows.
# Communication
**TODO:** Who do we notify when we have questions, want to make changes, or just inform people about the service. 

# Monitoring, Notifications, Logs
## Monitoring
**TODO:** List/links how the operator/service is monitor (nagios, splunk, grafana, etc)

## Notifications
Cron owners (i.e. SWE developers) will tell us when something has gone wrong, or if they're unable to interact with Argo Workflows in some way.

Also, the `eit-swe-cronjob` Helm chart has a exit-handler that will spawn a Slack container to send a message on failure. The Slack channel is configurable in the Helm chart.

## Logging
Assuming that you have the [Argo CLI](https://github.com/argoproj/argo-workflows/releases) installed, the `argo logs` command will get you the logs of the pod, but only if the pod/logs still exist. They will continue to exist in Splunk however.


### Get log output of jobs
The workflow names conveniently map to pod names, so you can use that information to view pod output logs to verify status:
```sh
argo logs abs-local-address-sync-1647590400
```

You can also use `kubectl` to do the same thing:
```sh
kubectl logs abs-local-address-sync-1647590400 main
```

Example output:
```sh
[Global flags]
      int ActiveProcessorCount                     = -1                                        {product} {default}
    uintx AdaptiveSizeDecrementScaleFactor         = 4                                         {product} {default}
    uintx AdaptiveSizeMajorGCDecayTimeScale        = 10                                        {product} {default}
    uintx AdaptiveSizePolicyCollectionCostMargin   = 50                                        {product} {default}
```

### Getting log of latest workflow submitted
If you just submitted a workflow (see 'Submitting a Workflow' below), then you can use `@latest` to get the latest workflow.
```sh
argo get @latest
```

### Splunk
In Splunk, instead of searching for the container name such as `sourcetype:swe-k8s:{container-name}`, such as `sourcetype:swe-k8s:photoload`, you have to search for the container name "main" and then by label name, e.g.
`index=eit_k8s_prod sourcetype=swe-k8s:main "kubernetes.labels.app_kubernetes_io/name"=photoload`. See the "Similarities and Differences between Cronjobs and Cron Workflows" section above for a little bit more information about the "main" container.



# Useful Commands
## Submitting a workflow
You can run a workflow from a cron workflow using the Argo CLI.

For example: `argo submit --from cronwf/bde-lib-student-patrons-cron`

# Maintenance
## Duties
The App Platforms team is responsible for maintaining the operator/service components.

## Upgrades
Upgrades should be performed via Helm/Flux. 

> NOTE: There is a SWE-developed service called cronmeta service that interfaces directly with the Argo API. Upgrades should be coordinated to ensure that this service doesn't break.

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

## Troubleshooting
### Checking the operator
```
kubectl describe deploy argo-workflows-server -n argo
```

### RBAC
Check if you can list/get/create work flows
```
kubectl auth can-i list cronworkflows
```

in a specific namespace:
```sh
kubectl auth can-i get cronworkflows --namespace swe-develop
```

```
kubectl auth can-i create cronworkflows
```

Masquerade as a different user:
```sh
kubectl auth can-i get cronworkflows --namespace swe-develop --as pmb5725
```

## Test Plan
### Get list of crons (with statuses)
Check last run/next run times:
```sh
argo cron list
```

Example output:
```sh
NAME                                     AGE    LAST RUN   NEXT RUN   SCHEDULE           SUSPENDED
abs-local-address-sync                   8d     11h        12h        0 4 * * *          false
academic-program-sync                    8d     12h        11h        0 3 * * *          false
```

You can also use `kubectl` to get the specific workflows:
```sh
kubectl get workflows
```

Example output:
```sh
NAME                                                STATUS      AGE
abs-local-address-sync-1647417600                   Succeeded   2d11h
abs-local-address-sync-1647504000                   Succeeded   35h
abs-local-address-sync-1647590400                   Succeeded   11h
academic-program-sync-1647414000                    Succeeded   2d12h
academic-program-sync-1647500400                    Succeeded   36h
academic-program-sync-1647586800                    Succeeded   12h
```