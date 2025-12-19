# Prometheus
[[_TOC_]]

# About
Prometheus is an open-source systems monitoring and alerting toolkit.  It is used to monitor varous services and metrics of the cluster.  This tool is critical for delivering information to varous grafana dashboards and monitoring service health.

## Documentation
**TODO:** Links to internal/external documentation to the operator/service, such as vendor docs, meeting notes, videos, etc. that may be helpful for the reader.

# Our Environment

## Deployment
Prometheus is deployed on every cluster. We use the [kube-prometheus-stack](https://artifacthub.io/packages/helm/prometheus-community/kube-prometheus-stack) chart to deploy this operator.  This deploys Prometheus, AlertManager, kube-metrics, and Grafana (which we do not use).

**TODO:** Overall, where is operator/service is deployed. For example, which clusters, servers, etc.

## Access
There are 2 ingress for each cluster.  
1) https://prom.(cluster).k8s.psu.edu - is used by a person to access Prometheus using auth-proxy.  UMGs members that can access this site can be found in the promethus-proxy.yaml [link to example] file.
1) https://prometheus.(cluster).k8s.psu.edu - is a basic auth access ingress for grafana.psu.edu to gather metrics for dashboards 

Example URL:
* https://prom.util.k8s.psu.edu
* https://prometheus.util.k8s.psu.edu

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
This service is monitored by Nagios.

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
Oveall, upgrades [follow the general HelmRelease Update documentation](https://git.psu.edu/webapp-infra/services/kubernetes/prod-services/-/blob/master/kubernetes/HOWTO.HelmReleaseUpdates.md)

Please note: Due to its size the monitoring.coreos.com_prometheuses.yaml CRD must be manually applied to the cluster using the following command: `kubectl replace -f monitoring.coreos.com_prometheuses.yaml`


## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

## Troubleshooting
**TODO:** List common errors and how to troubleshoot them.

## Test Plan

### Upgrade test plan
After a chart's major version) the following items listed here must be successful before moving to the next version:
1) All Pods start up and green (if node exporter is upgraded, it does a rollout upgrade on each node which may take up to 5 mins to complete)
1) Can access prometheus website i.e. (https://prom.qa.k8s.psu.edu)
    - Can query prom: starboard_exporter_vulnerabilityreport_image_vulnerability{image_namespace="monitoring"}
1) Can access alertmanager website (https://am.qa.k8s.psu.edu/#/alerts)
    - Can query alertmanager: namespace="montoring"
1) Can see prometheus data get passed to grafana. Examples [k8s etc](https://grafana.psu.edu/d/c2f4e12cdf69feb95caa41a5a1b423d9/etcd?orgId=1&var-datasource=k8s-qa&var-cluster=kube-etcd) or [starboard report](https://grafana.psu.edu/d/cC11lc_nk/starboard-vulnerability-reports?orgId=1)

