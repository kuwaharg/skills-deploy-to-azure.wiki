# k8s-event-logger
[[_TOC_]]

# About
This tool simply watches Kubernetes Events and logs them to stdout in JSON to be collected and stored by your logging solution, e.g. fluentd or fluent-bit.  These can then be found in Splunk.

https://github.com/max-rocket-internet/k8s-event-logger

## Documentation
**TODO:** Links to internal/external documentation to the operator/service, such as vendor docs, meeting notes, videos, etc. that may be helpful for the reader.

# Our Environment

## Deployment
k8s event logger is deployed on all k8s clusters (on-prem and covid-AWS cluster)

## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components
**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

## Dependencies
**TODO:** What services are dependent on this operator/services

## Repositories
**TODO:** What repositories are related to this operator/service? 

Flux Repos:
- Util: https://git.psu.edu/k8s/flux/flux-util-prod-a/-/tree/master/k8s-event-logger

Helm Charts:
- https://artifacthub.io/packages/helm/deliveryhero/k8s-event-logger

Examples:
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
**TODO:** How to upgrade the operator/service

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.