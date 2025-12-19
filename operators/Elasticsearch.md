# Elasticsearch
[[_TOC_]]

# About
Elasticsearch is a Java-based application that serves the following purposes in our environment:
* Web search service, e.g. dimc.psu.edu
* Storing [Jaeger](Jaeger.md) traces
* Kibana

At the moment, it is exclusively used by SWE.

## Documentation
**TODO:** Links to internal/external documentation to the operator/service, such as vendor docs, meeting notes, videos, etc. that may be helpful for the reader.

Chris Pike on Elasticsearch indices:
> IIQ is the source, it just needs indexed so service accounts can be added to groups
> but there is no process to completely recreate it
> like we do with the standard and limited accounts every day

> there is an index for service accounts which we don't have any way to recreate


# Our Environment

## Deployment
For production, Elasticsearch is separated into a different cluster: the `util` cluster. It's available at https://es.util.k8s.psu.edu/
For non-production, Elasticsearch is within the same cluster (i.e. not in a separate cluster). An example would be QA: https://es.qa.k8s.psu.edu/

## Access
### Web UI access
The URL for the Elasticsearch Kibana console for util-prod is https://kibana.util.k8s.psu.edu/app/home#/.

The credentials can be found in the K8S secret `es-swe-prod-es-elastic-user`. You can use this command in the `util-prod` context to retrieve the password:
```sh
$ kubectl get secret -n elastic-system es-swe-prod-es-elastic-user -o jsonpath='{.data.elastic}' | base64 --decode
```

The username is `elastic`.

### REST API access
Elasticsearch can be managed using the REST API. It is locked down by IP range using an Nginx whitelist.

Anonymous read-only access is available by default for certain functionality.

For example, you can use your browser to go to the following URLs:
- https://es.util.k8s.psu.edu/_cat/indices?v
- https://es.util.k8s.psu.edu/_cat/aliases?v
- https://es.util.k8s.psu.edu/_cluster/health?v


For admin access, the username is "elastic". You can get password from the Kubernetes secret `es-swe-prod-es-elastic-user` in util-prod.
Admin access is used for managing the cluster such as closing and deleting indices, or updating configuration settings.

For example:
```sh
curl -X POST -u "elastic:PASSWORD" 'https://es.util.k8s.psu.edu/prod-k8s.person-22.09.12.10.03.13.standard/_close'
```
would close the index named `prod-k8s.person-22.09.12.10.03.13.standard`.

```sh
curl -X DELETE -u "elastic:PASSWORD" 'localhost:9200/prod-k8s.person-22.10.15.10.12.19.standard'
```
would then delete the index

**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components

Each environment contains:
 - [operator](https://www.elastic.co/guide/en/cloud-on-k8s)
 - [elasticsearch cluster](https://www.elastic.co/guide/en/enterprise-search/current/introduction.html) which includes kibana.

**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

## Dependencies
SWE Production:
- Search Service
- CPR
- CIDR-service

SWE's indices are named like this:
> 22.10.15.10.12.19
which would indicate that the date is October 15, 2022 at 10:12:19

Non-Production:
- [Jaeger](Jaeger.md)

## Repositories
- Flux Repos
  - Elasticsearch operator and cluster configuration files are in the `elastic-system` directory of the cluster's flux repo.


# Communication
Many of SWE's critical applications (i.e. DIMC and CPR) depend on elastic-search in the util cluster.  Communication with them is via psu-software slack. 

# Monitoring, Notifications, Logs
## Monitoring
Nagios monitors the production services that use elastic.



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
The following is about upgrading elasticsearch.

### Preparation 
To prepare for upgrading elasticsearch do the following:
- Review release notes for dependencies and breaking changes.
- Ask a member of SWE to review release notes and breaking changes
- Do the upgrade on Q/A first.

### Upgrade the ECK operator
1) Download the CRD for the version of ECK you are upgrading to and add them to the repo
```sh
wget https://download.elastic.co/downloads/eck/<VERSION>/crds.yaml
```
1) Download the operator yaml for the version of EKS you are upgrading to and add them to the repo
```sh
wget https://download.elastic.co/downloads/eck/<VERSION>/operator.yaml
```
2) Push your update to the repo
3) Monitor the pods as they upgrade
4) Perform any testing.
   
### Upgrading elasticsearch/kibana
1) Update the version number in `elasticsearch.yaml` and `kibana.yaml` configuration files.
2) Push your update to the repo
3) Monitor the pods as they upgrade
4) Perform any testing.

## Backups/snapshots
Elasticsearch has a built-in snapshot feature. Snapshots and restores are done using the Kibana console (see `Web UI access` above). The direct link is https://kibana.util.k8s.psu.edu/app/management/data/snapshot_restore/snapshots

There are different snapshot schedules:
* One schedule will save all indices at 8 PM EST everyday. This takes about 15 minutes for 5.8 GB of data (all indices: compressed index mappings and setting files, uncompressed data)
* Another schedule will save only the Person CPR index at 3 AM EST everyday.

The snapshots were previously configured to save to Minio S3, but have since been configured to save snapshots to the S3 bucket `psu-swe-prod1-elasticsearch-backup` (in the `psu-aws-up-swe-gen-prod` AWS account).

The S3 bucket and IAM user are setup in [Terraform](https://git.psu.edu/swe-tf/tf-aws-prod1-live/-/tree/master/us-east-1/s3elasticsearch-backup).

See https://adithya.dev/s3-snapshots-for-elasticsearch-via-kibana/ on how to register a repository.

As of November 2022, we haven't had a chance to test restoring a snapshot. 

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

## Troubleshooting
- https://es.util.k8s.psu.edu/_cat/indices?v
- https://es.util.k8s.psu.edu/_cat/aliases?v
- https://es.util.k8s.psu.edu/_cluster/health?v
- https://es.util.k8s.psu.edu/_cat/shards?h=index,shard,prirep,state,unassigned.reason has the list of indices that are having problems
- https://es.util.k8s.psu.edu/_cat/shards?v&h=n,index,shard,prirep,state,sto,sc,unassigned.reason,unassigned.details&s=sto,index is also useful for troubleshooting

You can exec into a ES pod and use the following to gracefull terminate Elasticsearch:
```sh
$ kill -15 7
```
With 7 being the default pid for ES inside the pods.

## Test Plan
Do the following to test if the upgrade was successful:
1) Access the jaeger website for the cluster you upgraded, where applicable.
2) Ask a member of SWE to test their applications to verify they are functioning as expected.
