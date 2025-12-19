# Cert Manager
[[_TOC_]]

# About
**TODO:** Short introduction about this operator/service.  What it is, how it is used, why is it important/needed.

## Documentation
**TODO:** Links to internal/external documentation to the operator/service, such as vendor docs, meeting notes, videos, etc. that may be helpful for the reader.

# Our Environment

## Deployment
**TODO:** Overall, where is operator/service is deployed. For example, which clusters, servers, etc.

## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components
**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

## Dependencies
**TODO:** What services are dependent on this operator/services or what does this service depend on.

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

## Troubleshooting
**TODO:** List common errors and how to troubleshoot them.
### The identifiers are not all linked to the same preauthorized Subject organization name/address

If you `kubectl describe cert -n <namespace> <certname> `the certificate you see the following message
```sh
    Message:               The certificate request has failed to complete and will be retried: Failed to wait for order resource "develop-voipapp-phone-psu-edu-tls-pvzf8-2508340144" to become ready: order is in "errored" state: Failed to create Order: 401 urn:ietf:params:acme:error:unauthorized: The identifiers are not all linked to the same preauthorized Subject organization name/address
```
Check that the domain is allowed in the ACME certificate manager.
1. Login to certmanager
2. In the side menu.  Enrollment -> ACME
1. Check the box next to `https://acme.sectigo.com/v2/InCommonRSAOV` and click Accounts button
1. In the "ACME Accounts" window, click the box next to the cluster you want to add the domain into, then click the edit button
1. Here you can add and remove domains you would like that cluster to mangage.
1. Click save

You will have to wait about 10-15 minutes for the cluster's cert manager to re-attempt the renewal.

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.

