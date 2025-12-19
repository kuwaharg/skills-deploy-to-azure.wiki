# Flux
[[_TOC_]]

# About
Flux is a tool that automates the deployment of containers to Kubernetes.  It does automated synchronization between a version control repository (git) and a cluster.

## Documentation
**TODO:** Links to internal/external documentation to the operator/service, such as vendor docs, meeting notes, videos, etc. that may be helpful for the reader.

# Our Environment

## Deployment
In our environment, Flux operates at two different levels:
- Cluster
- Namespace

## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

You need access to the following things to maintain flux
- k8s GitLab Repo
- Keybase sweinfra.sudo repo
- The k8s clusters

Because Flux can operate at both the cluster and namespace level, some Flux Git repos are for complete clusters (such as rancher), and some are for namespaces.
NOTE: Individual namespace Flux repos are controlled by a corresponding cluster-level Flux repo. So a namespace-level Flux repo must be updated at the cluster-level Flux repo.

TODO: Organize the repos in GitLab in a way that makes it easier to distinguish between namespace-level and cluster-level Flux repos.

## Components
**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

fluxcloud - used to notify via slack when something is being applied to the cluster.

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
Grafana: [https://grafana.psu.edu/d/vJMuruVWk/flux?orgId=1](https://grafana.psu.edu/d/vJMuruVWk/flux?orgId=1)

**TODO:** List/links how the operator/service is monitor (nagios, splunk, grafana, etc)

## Notifications
When flux take action on the cluster the fluxcloud pod sends a message to slack or teams on what was pushed to the clusters.

**TODO:** List how we are notified when something goes wrong and what channels it uses for those notifications (slack, teams, etc.)

## Logging
You can use `stern` to view flux logs on each cluster

Example:

The flux pod name is `flux-b49f8455-dp7jt`.  To view the logs you'd type: `stern flux-b -n flux`

# Useful Commands
The command line `fluxctl` is useful for troubleshooting fluxctl.  Mostly to determine if it is stuck.  See [Troubleshooting](#troubleshooting).

# Maintenance
## Duties
**TODO:** Outline what teams/people are responsible for the care and feeding for the operator/service components.

## Upgrades

### Prep
Before performing any maintenance on flux, make sure you are properly prepared with the following:

- k8s-bootstrap repo from Keybase
    - `git clone keybase://team/sweinfra.sudo/k8s-bootstrap`
- utils repo from the k8s in GitLab
    - `git clone git@git.psu.edu:k8s/utils.git`
- Flux repo added to helm
    - `helm repo add fluxcd https://charts.fluxcd.io`

If you already have these repositories, make sure they are up-to-date.

### Actual upgrade
To upgrade flux to a newer version, do the following:

1. Identify the new helm chart version for flex.  In this example it is 1.11.3

```
% helm search repo flux                        
NAME                	CHART VERSION	APP VERSION	DESCRIPTION                                       
fluxcd/flux         	1.11.3       	1.24.2     	Flux is a tool that automatically ensures that ...
```
NOTE: The version listed in flux-values.yaml is the chart version (not the app version)

2. In the `util/bootstrap/setup-flux.sh` script, update the `fluxcd/flux` version to match the helm chart.

1. Navigate to the k8s-bootstrap directory of the cluster you would like to upgrade flux. Remain in this directory as it contains all the certificates and values you need for the upgrade.

1. *Very important!* Double check your `kubectx` is in the correct cluster.

1. Run the `util/bootstrap/setup-flux.sh` script to upgrade flux.

1. Monitor the flux pod while the old one terminates and the new one is created

1. Once the pod is ready, verify the flux version number.
    - `kubeutil get pod flux-<ID>`
    - Look for the docker version number and verify it matches with the app version seen in 
1. Commit any changes to git.

## Tasks
### Moving a flux repo
If a cluster's flux repository needs to move, do the following:

1. Navigate to the k8s-bootstrap directory of the cluster you would like move the flux repo. Remain in this directory as it contains all the certificates and values you need for the upgrade. 
1. Edit the `flux-values.yaml` files
    - Change the Git repo URL to the new location
1. Run the `util/bootstrap/setup-flux.sh` script to upgrade flux.

1. Monitor the flux pod while the old one terminates and the new one is created

1. Once the pod is ready, monitor the flux logs to verify it is successfully pulling from the correct repo.

1. Commit any changes to git.

### Adding/Removing a registry
If the a location for charts and docker images moves, do the following so flux can find it:
1. Navigate to the k8s-bootstrap directory of the cluster you would like move the flux repo. Remain in this directory as it contains all the certificates and values you need for the upgrade. 
1. Edit the `flux-values.yaml` file
    - Under `registry:`, Add/remove any image registries from the `includeImage:` configuration
1. Run the `util/bootstrap/setup-flux.sh` script to upgrade flux.

1. Monitor the flux pod while the old one terminates and the new one is created

1. Once the pod is ready, monitor the flux logs to verify it is successfully pulling from the correct repo.

1. Commit any changes to git.
## Troubleshooting

Check if flux is sucessfullying syncing with its git repo: `fluxctl sync --k8s-fwd-ns=<namespace>`

Example of sucessful message:
```sh
% fluxctl sync --k8s-fwd-ns=flux       
Synchronizing with ssh://git@git.psu.edu/k8s/flux/flux-dev
Revision of main to apply is 527454a
Waiting for 527454a to be applied ...
Done.
```
If you do not see `Done` and the command timesout, flux may be stuck on applying a commit.  Find that commit in the logs, and determine why it is stuck with the commit.

Most likely, the flux is stuck as it tries to finalize a delete.

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.
