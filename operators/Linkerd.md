# Linkerd
- [Linkerd](#linkerd)
- [About](#about)
  - [Documentation](#documentation)
- [Our Environment](#our-environment)
  - [Deployment](#deployment)
  - [Access](#access)
  - [Components](#components)
  - [Dependencies](#dependencies)
  - [Repositories](#repositories)
- [Communication](#communication)
- [Monitoring, Notifications, Logs](#monitoring-notifications-logs)
  - [Monitoring](#monitoring)
    - [Linkerd Dashboards](#linkerd-dashboards)
  - [Notifications](#notifications)
  - [Logging](#logging)
- [Useful Commands](#useful-commands)
- [Maintenance](#maintenance)
  - [Duties](#duties)
  - [Upgrades](#upgrades)
    - [Perform a version check](#perform-a-version-check)
    - [Prep](#prep)
      - [k8s-bootstrap repo from Keybase](#k8s-bootstrap-repo-from-keybase)
      - [utils repo from the k8s in GitLab](#utils-repo-from-the-k8s-in-gitlab)
    - [Procedure](#procedure)
      - [Install steps](#install-steps)
      - [Upgrade steps](#upgrade-steps)
    - [Verification](#verification)
      - [Verify control plane upgrade](#verify-control-plane-upgrade)
      - [Upgrade data plane](#upgrade-data-plane)
  - [Uninstall](#uninstall)
  - [Tasks](#tasks)
  - [Troubleshooting](#troubleshooting)
    - [Common errors](#common-errors)
      - [Bad Certificate](#bad-certificate)
        - [Solution](#solution)
  - [Test Plan](#test-plan)
- [TODO](#todo)

# About
Linkerd is a service mesh solution.

    The feature set is broad, but can be divided into three classes:
        * Reliability features. Request retries, timeouts, canaries (traffic splitting/shifting), etc.
        * Observability features. Aggregation of success rates, latencies, and request volumes for each service, or individual routes; drawing of service topology maps; etc.
        * Security features. Mutual TLS, access control, etc.
    - from https://buoyant.io/service-mesh-manifesto/

## Documentation
**TODO:** Links to internal/external documentation to the operator/service, such as vendor docs, meeting notes, videos, etc. that may be helpful for the reader.

# Our Environment

## Deployment
Used for all services, doesn't matter what the cluster location is.
Ingress controllers are linkerd via a sidecar. Therefore they are all mTLS'ed.

## Access
- [Linkerd - Q/A](https://linkerd.qa.k8s.psu.edu/namespaces)
- [Linkerd - Production](https://linkerd.k8s.psu.edu/namespaces)
- [Linkerd - Util](https://linkerd.util.k8s.psu.edu/namespaces)

**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components
**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

## Dependencies
**TODO:** What services are dependent on this operator/services

## Repositories
**TODO:** What repositories are related to this operator/service? 

Examples:
- Helm Charts
- Flux Repos
- Docker Repo
- Developer Code
- Harbor/Nexus Registry

# Communication
**TODO:** Who do we notify when we have questions, want to make changes, or just inform people about the service. 

# Monitoring, Notifications, Logs
## Monitoring
**TODO:** List/links how the operator/service is monitor (nagios, splunk, grafana, etc)

### Linkerd Dashboards
The Linkerd dashboards are available at:
- Production: https://linkerd-grafana.k8s.psu.edu
- QA: https://linkerd-grafana.qa.k8s.psu.edu/
- Dev: https://linkerd-grafana.dev.k8s.psu.edu/

## Notifications
**TODO:** List how we are notified when something goes wrong and what channels it uses for those notifications (slack, teams, etc.)

## Logging
**TODO:** How do we find the logs for this service.  For example, link to Splunk search, commands to get logs etc.

# Useful Commands
`linkerd check`

`linkerd tap` is like a lightweight TCP dump

`kgns linkerd` to get linkerd namespaces

# Maintenance
## Duties
**TODO:** Outline what teams/people are responsible for the care and feeding for the operator/service components.

## Upgrades

### Perform a version check
```sh
$ linkerd version
```

> NOTE: Be careful when upgrading to linkerd v2.11. There is a [breaking change](https://linkerd.io/2.11/tasks/upgrade/#other-changes) that affects us since we run on Kubernetes 1.20 still (PodSecurityPolicy resources not installed by default since they are derpecated in Kubernetes 1.21, and there is no way to install them using the Linkerd CLI - it can only be done with Helm). The last time we tried to upgrade while we were on 1.20, we received errors in the Linkerd controller pods that it couldn't communicate with the Kubernetes API server).

### Prep
Before performing any maintenance on linkerd, make sure you are properly prepared with the following:

#### k8s-bootstrap repo from Keybase
```sh
$ git clone keybase://team/sweinfra.sudo/k8s-bootstrap
```

#### utils repo from the k8s in GitLab
```sh
$ git clone git@git.psu.edu:k8s/utils.git
```

### Procedure
In the utils repo from the previous step, find the `setup-linkerd.sh` script in the scripts directory.
This is a wrapper script for installing and upgrading Linkerd using the CLI.

The overall process:
1. Upgrade linkerd control plane first
2. Upgrade extensions
3. Rolling restart of all pods in all namespaces after upgrade process is complete to get new linkerd side cars: `k rollout` (or `kubectl -n <namespace> rollout restart deploy` if you want to target specific namespaces)

See https://linkerd.io/2.10/tasks/upgrade/#with-linkerd-cli for CLI reference if needed.

#### Install steps
Example of doing a new install of Linkerd 2.10.2
```bash
$ bash setup-linkerd.sh 2.10.2
```

#### Upgrade steps
Example of upgrading from 2.10.2 to 2.11.5:

```sh
$ bash setup-linkerd.sh 2.11.5 upgrade
```
It is highly recommended that upgrades be done one version at a time.

Valid versions:
- 2.10.2
- 2.11.5
- 2.12.4
- 2.13.5

> NOTE: The Linkerd Grafana dashboard needs to be manually created/migrated on 2.12.4 and above

### Verification
Whether you're performing an install or an upgrade, follow the steps below to verify that everything is working correctly.

#### Verify control plane upgrade
Check to make sure everything is healthy by running
```sh
$ linkerd check
```

Verify control plane version
```sh
$ linkerd version
```

#### Upgrade data plane
Upgrading the data plane (i.e. the linkerd side car containers attached to each pod that uses linkerd) simply requires a rolling restart.

```sh
$ k rollout
```

If you want to target specific namespaces:
```sh
$ kubectl -n <namespace> rollout restart deploy
```

Recommended commands for production:
```
$ for deployment in `kubectl get deployments -n swe-production --no-headers -o custom-columns=":metadata.namespace,:metadata.name" | sed -E 's/[[:space:]]{2,}/,/g'`; do echo $deployment | awk -F ',' '{system("kubectl rollout restart deployments/" $2 " -n " $1); system("sleep 20")}'; done
$ for deployment in `kubectl get deployments -n linkerd-jaeger --no-headers -o custom-columns=":metadata.namespace,:metadata.name" | sed -E 's/[[:space:]]{2,}/,/g'`; do echo $deployment | awk -F ',' '{system("kubectl rollout restart deployments/" $2 " -n " $1); system("sleep 20")}'; done
$ for deployment in `kubectl get deployments -n linkerd-viz --no-headers -o custom-columns=":metadata.namespace,:metadata.name" | sed -E 's/[[:space:]]{2,}/,/g'`; do echo $deployment | awk -F ',' '{system("kubectl rollout restart deployments/" $2 " -n " $1); system("sleep 20")}'; done
$ for deployment in `kubectl get deployments -n ingress --no-headers -o custom-columns=":metadata.namespace,:metadata.name" | sed -E 's/[[:space:]]{2,}/,/g'`; do echo $deployment | awk -F ',' '{system("kubectl rollout restart deployments/" $2 " -n " $1); system("sleep 15")}'; done
```

## Uninstall
If for some reason Linkerd needs to be uninstalled, see the following documentation: https://linkerd.io/2.10/tasks/uninstall/

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

## Troubleshooting
When other operators are complaining about linkerd, it is best to first do a check to see what is failing.

1. Have linkerd CLI installed on your computer.
1. Make sure you kubectx is on the cluster you wish to analyze.
1. Execute `linkerd check --proxy` to check the status of both linkerd control plane and data plane components
1. Review the results for problem areas.

See https://linkerd.io/2.10/tasks/troubleshooting/ for more information.

### Common errors

#### Bad Certificate
There are various components of linkerd that have their own TLS certificates. 

The linkerd documentation says the following with regards to TLS certificates:

> By default, when Linkerd is installed
> with the Linkerd CLI or with the Linkerd Helm chart, TLS credentials are
> automatically generated for all of the webhooks. If these certificates expire
> or need to be regenerated for any reason, performing a
> Linkerd upgrade (using the Linkerd CLI or using Helm) will
> regenerate them.

> Use the linkerd upgrade command to upgrade the control plane. This command
> ensures that all of the control plane’s existing configuration and mTLS secrets
> are retained


Running `linkerd check --proxy` will tell you if there are any existing certitficate issues or impending certificate issues.

The command will return an exit code (`echo $?`):

    1 - indicates there are existing certificate issues in the linkerd controlplane
    0 - indicates that there aren't any existing certificate issues in the linkerd controlplane

When there is a certificate issue, you may see errors like this:
```sh
linkerd-webhooks-and-apisvc-tls
-------------------------------
× proxy-injector webhook has valid cert
anchors not within their validity period:
* 218407477797353127299082524088764675103 linkerd-proxy-injector.linkerd.svc not valid anymore. Expired on 2022-05-18T14:50:58Z
```

##### Solution
- Do an in-place upgrade of linkerd (see #Upgrades above). Be sure to upgrade to the same version of linkerd, rather than a newer version. 

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.

# TODO
- [Setup automatic rotation of TLS certificates](https://linkerd.io/2.10/tasks/automatically-rotating-webhook-tls-credentials/) (OR setup certificate monitoring via cronjob)
