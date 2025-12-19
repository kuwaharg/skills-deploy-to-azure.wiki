
# Fluentd
[[_TOC_]]

# About
Fluentd is an open source data collector for unified logging layer.  In our enviroment is used to to move k8s logs to Splunk.

## Documentation

Fluend Website - https://www.fluentd.org
Fluend GitHub - https://github.com/fluent

# Our Environment

## Deployment
Fluentd is deployed in most clusters with in the `kube-system` namespace.

## Access
To access the k8s splunk logs, a person must be a member of 'umg/psu.splunk.eit_software_engineering'.  Contact the splunk team to add a member to this group. 

## Components

### Docker File
We create our own fluentd docker image which can be found at: https://git.psu.edu/ais-swe/docker/fluentd-splunk-debian.  See upgrades on how to maintain this image.

### In k8s cluster
A fluentd pod is deployed on each node.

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
K8s logging is sent to their respective splunk indexs:
- Prod: eit_k8s_prod
- Q/A: eit_k8s_qa
- Util: eit_k8s_util_prod
- CT-Prod: eit_k8s_covid_prod
- CT-Dev: eit_k8s_covid_qa

# Useful Commands
**TODO:** Any commands that are useful for the service

# Maintenance
## Duties
- App Platform's k8s team: Upgrade and maintain the fluentd operator, ensure logs are going to splunk
- Splunk Service Team: Provides Splunk instance to ship logs to, manage UMG for access
- SWE: Uses splunk logs for monitoring and troubleshooting their deployments

## Upgrades
**TODO:** How to upgrade the operator/service

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

## Troubleshooting
**TODO:** List common errors and how to troubleshoot them.

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.

