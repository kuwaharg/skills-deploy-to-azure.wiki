# Fluxv2
[[_TOC_]]

# About
Flux v2 is a GitOps tool for Kubernetes that automates cluster updates directly from Git. By continuously syncing changes from a version-controlled repo, Flux ensures that the cluster’s state aligns with what's defined in Git, making updates traceable, auditable, and easily reversible. It’s essential for Kubernetes admins as it boosts reliability and consistency, simplifying operations at scale and supporting safer deployments with features like canary releases and progressive delivery.

## Documentation

[Official Flux documentation](https://fluxcd.io/flux/)


# Our Environment

## Deployment

### Installation
How to install Flux v2 on a cluster can be found in this HOW-TO documentation.

**TODO:** Overall, where is operator/service is deployed. For example, which clusters, servers, etc.

### Repository Structure
Here is a high level description of a typical repository directory structure.  This repository is structured loosely based on the [monorepo](https://fluxcd.io/flux/guides/repository-structure/) and [flux2-kustomize-helm-example](https://github.com/fluxcd/flux2-kustomize-helm-example) approaches with some inspiration from [flux2-multi-tenancy](https://github.com/fluxcd/flux2-multi-tenancy).

It's organized in a way so that important controllers such as sealed-secrets are provisioned before applications that use it, along with other similar dependency links.

Below are descriptions for these high level directories and what typically goes there.
```sh
.
├── apps
│   ├── base
│   ├── <cluster-name>
│   └── <cluster-name>-dr
├── cluster
│   ├── <cluster-name>
│   │   ├── apps.yaml
│   │   ├── flux-system
│   │   ├── infrastructure.yaml
│   │   └── tenants.yaml
│   └── <cluster-name>-dr
│       ├── apps.yaml
│       ├── flux-system
│       ├── infrastructure.yaml
│       └── tenants.yaml
├── infrastructure
│   ├── base
│   │   ├── configs
│   │   └── controllers
│   ├── <cluster-name>
│   │   ├── configs
│   │   └── controllers
│   └── <cluster-name>-dr
│       ├── configs
│       └── controllers
└── tenants
    ├── base
    │   ├── tenant-1
    │   ├── ...
    │   └── tenant-n
    ├── <cluster-name>
    │   ├── tenant-1
    │   ├── ...
    │   └── tenant-n
    └── <cluster-name>-dr
        ├── tenant-1
        ├── ...
        └── tenant-n
```

#### apps/base
The base of most of the (non-tenant/infrastructure) applications that are deploy to the cluster.  Organized by a directory for each application.

#### apps/<cluster-name> (qa, util, or prod)
The kustomizations of the apps deployed to the cluster. Organized by a directory for each application deployed in that namespace.  Defined by the `apps.yaml` file in the cluster directory.

#### apps/<cluster-name>-dr (qa, util, or prod)
The kustomizations of the apps deployed on the DR cluster. Organized by a directory for each application deployed in that namespace.  Defined by the `apps.yaml` file in the cluster directory.

#### cluster/<cluster-name> & cluster/<cluster-name>-dr
Entry point for flux v2.  Keeps the flux operator configuration along with flux kustomization yaml files to the Apps, Infrastructure, and Tenants directories.

#### infrastructure/base
The base of most of the infrastructure applications that are deploy each cluster.  Organized by a directory for each application deployed in that namespace.

#### infrastructure/<cluster-name>/configs & cluster/<cluster-name>-dr/configs
Configuration files needed for initial cluster setup.  Defined by the `cluster\<cluster-name>\infrastructure.yaml` file in the cluster directory.

Typically includes:
- azure-oidc-rbac: Cluster RBAC mapped it Azure groups
- cert-manager: issuers and issuer secrets
- Storage Classes

#### infrastructure/<cluster-name>/controllers & infrastructure/<cluster-name>-dr/controllers
Operators that are needed for initial cluster start up.  Defined by the `cluster\<cluster-name>\infrastructure.yaml` file in the cluster directory.  

Typically includes the following:
- cert-manager
- flux-system (notifications)
- ingress
- sealed-secrets
- vsphere
- velero

#### tenants/base/<tenant-name>
This is where tenants (a.k.a customers) base configuration configuration lives. This helps keep things consistant over many clusters. Files here define the customer namespace, RBAC, and where to pull their configurations.

#### tenants/base/<tenant-name>
With the exception of a testing name space, most directories in here contain the following:
- namespace.yaml - To define the customer's namespace.
- rbac.yaml - Defines the RBAC for the namespace
- repository.yaml - Defines the `GitRepository` for the customer's namespace
- flux-git-deploy.yaml - Defines the sealed-secret to access the customer's git repo
- kustomization.yaml - Defines all the resources (above files)

Files for the testing namespace are kept in the testing directory, these are usually by the Application Platform team for cluster testing

### Flux's Order of Deployment to cluster
When you bootstrap a cluster with fluxv2, you define the path in the repository where it should start first. In our deployment, we typically use the `cluster` directory in the repository.  There, flux finds a `Kustomization` files which guide it to other areas of the repository for it to pick up additional configurations.

As mentioned in the repository structure section, our cluster directory contains kustomization yaml files that direct flux to Apps, Infrastructure, and Tenants directories.  

Here is an example Kustomization file:
```yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: apps
  namespace: flux-system
spec:
  interval: 10m0s
  dependsOn:
    - name: infra-configs
  sourceRef:
    kind: GitRepository
    name: flux-system
  path: ./apps/dev
  prune: true
  wait: true
  timeout: 5m0s

```
> Note: the `dependsOn` field tells flux to not apply these files until the items in the `infra-configs` kustomization has been applied successfully.



```mermaid
stateDiagram
  [*] --> cluster
  cluster --> infrastructure/<cluster-name>/configs
  infrastructure/<cluster-name>/configs --> infrastructure/<cluster-name>/controllers
  infrastructure/<cluster-name>/controllers --> apps/<cluster-name>
  apps/<cluster-name> --> tenants/<cluster-name>
```


## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components
### Command Line Interface (CLI)
To install Flux, first you’ll need to download the flux CLI. Then using the CLI, you can deploy the Flux controllers on your clusters and configure your first GitOps delivery pipeline.

Installation: 
[Follow this documentation on installing the flux CLI](https://fluxcd.io/flux/installation/#install-the-flux-cli)

### Controllers
Flux is constructed with the GitOps Toolkit components.

- [Source Controller](https://fluxcd.io/flux/components/source/) - provide a common interface for artifacts acquisition
- [Kustomize Controller](https://fluxcd.io/flux/components/kustomize/) - running continuous delivery pipelines for infrastructure and workloads defined with Kubernetes manifests and assembled with Kustomize.
- [Helm Controller](https://fluxcd.io/flux/components/helm/) - declaratively manage Helm chart releases with Kubernetes manifests
- [Notification Controller](https://fluxcd.io/flux/components/notification/) - handling inbound and outbound events
- [Image automation controllers](https://fluxcd.io/flux/components/image/) - Update a Git repository when new container images are available

## Dependencies
Flux is depends on a k8s cluster that meets its requirements.  You can check if yours does by using the `flux check` command.

Our cluster's operation and our customers deployments depend on flux's operation.

## Repositories
The flux v2 repositories that manage our cluster currently live at: https://git.psu.edu/k8s/flux/v2

# Communication
**TODO:** Who do we notify when we have questions, want to make changes, or just inform people about the service. 

# Monitoring, Notifications, Logs
## Monitoring
**TODO:** List/links how the operator/service is monitor (nagios, splunk, grafana, etc)

## Notifications
Flux can be configured to notify you via teams or slack.  We have ours notify us via Teams's flux channel of any git actions in our repository.

In our repository structure, notification configurations are found in the `infrastructure\controller\flux-system\notifications` directory.

[Learn more about flux notifications in their documentation here](https://fluxcd.io/flux/components/notification/).

## Logging
Flux service logs are sent to splunk along with everyone else.  Usually any error with a GitRepository, or Kustomization can be see in the k8s events.

[Learn more about flux logging in their documentation here](https://fluxcd.io/flux/monitoring/logs/)

# Useful Commands

`kustomize build` - Great for testing an app's deployment overlay before committing it to the repository.

`flux show all -A` - Get a status of everything related to flux

`flux show kustomization -A` - See the status of flux in reconciling kustomization.

`flux suspend <hr or kustomization> <name> && sleep 5 && flux resume <hr or kustomization>` - Sort of a "turn it off and back on" fix when a helm release or kustomization has timed out or has an error.

# Maintenance
## Duties
**TODO**

### Creating a new helm release

## Bootstrap a new cluster


## Upgrades
**TODO:** How to upgrade the operator/service
To upgrade flux v2 with git, navigate to the directory that contains the gotk-componets.yaml.  This is typically in the ./cluster/flux-system directory of the cluster.

```sh
flux install \
--components-extra image-reflector-controller,image-automation-controller \
--export > gotk-components.yaml
```

Review the changes, then commit them.

## Tasks

### Renewing Flux project access token (Gitlab)
The project access token that each cluster-level Flux uses to read/write to Git repositories expire in less than 1 year.

You might notice Teams alerts like these:
> failed to checkout and determine revision: unable to list remote for 'https://git.psu.edu/k8s/flux/v2/flux-util-prod-a.git': authentication required

This requires generating a new project access token in the respective Git repository. In this example, we'll renew the token for `swe-production-dr`.

0. First, make sure you have the Flux CLI installed.

1. Check version of the Flux CLI and what's running in the cluster:
```sh
❯ flux version
flux: v2.2.2
distribution: flux-v2.2.2
```
"distribution" is the cluster version

2. The version of Flux that gets installed in the cluster is based on the Flux CLI version. If needed, change Flux CLI versions like so:
```sh
curl -s https://fluxcd.io/install.sh | sudo FLUX_VERSION=2.2.2 bash
```

3. Switch to desired cluster. Example:
```sh
kubectx swe-production-dr
```

4. Generate [gitlab token](https://git.psu.edu/k8s/flux/v2/flux-prod/-/settings/access_tokens) (it needs maintainer API access) and export it in shell. Example:
```sh
export GITLAB_TOKEN=glpat-*
```

5. Run the `flux bootstrap` commands accordingly. For example, see:
https://git.psu.edu/k8s/flux/v2/flux-prod, which says to run this:
```sh
flux bootstrap gitlab \
	--components-extra=image-reflector-controller,image-automation-controller \
	--hostname=git.psu.edu \
	--token-auth \
	--owner=k8s/flux/v2 \
	--repository=flux-prod \
	--branch=main \
	--path=cluster/prod-dr/
```

6. You may need to restart all pods in `flux-system` namespace for changes to take effect.

## Troubleshooting
**TODO:** List common errors and how to troubleshoot them.

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.

# Migration Strategy
