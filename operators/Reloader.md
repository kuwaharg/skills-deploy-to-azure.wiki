# Reloader
[[_TOC_]]

# About
A Kubernetes controller to watch changes in ConfigMap and Secrets and do rolling upgrades on Pods with their associated Deployment, StatefulSet, DaemonSet and DeploymentConfig.  

For example when a certificate is automaticily renewed, Reloader restarts the service so the certificate is implmented. 

## Documentation
Documentation about Reloader can be found in its [https://github.com/stakater/Reloader/blob/master/README.md](GitHub README file).

# Our Environment

## Deployment
This operator is deployed on all our clusters and lives in the `kube-system` namespace.

## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components
**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

## Dependencies
**TODO:** What services are dependent on this operator/services or what does this service depend on.

## Repositories

### Source Code
Reloader is maintained in the following repo: [https://github.com/stakater/Reloader](https://github.com/stakater/Reloader)

### Helm Chart
Reloader's Helm Chart is maintained at: https://stakater.github.io/stakater-charts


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

## Notifications
**TODO:** List how we are notified when something goes wrong and what channels it uses for those notifications (slack, teams, etc.)

## Logging
**TODO:** How do we find the logs for this service.  For example, link to Splunk search, commands to get logs etc.

# Useful Commands
**TODO:** Any commands that are useful for the service

# Maintenance
## Duties
**TODO:** Outline what teams/people are responsible for the care and feeding for the operator/service components.

## Upgrades
Overall, upgrades [follow the general HelmRelease Update documentation](https://git.psu.edu/webapp-infra/services/kubernetes/prod-services/-/blob/master/kubernetes/HOWTO.HelmReleaseUpdates.md)

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

## Troubleshooting
**TODO:** List common errors and how to troubleshoot them.

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.

