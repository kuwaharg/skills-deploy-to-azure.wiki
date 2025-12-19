# Harbor
Harbor is an open source container registry. It can be accessed at https://registry.psu.edu

NOTE: Harbor is a CNCF project.

- [Harbor](#harbor)
  - [Purpose of Service](#purpose-of-service)
    - [Users](#users)
  - [Scope of Service](#scope-of-service)
  - [Service Support](#service-support)
  - [Monitoring and Alerting](#monitoring-and-alerting)
    - [Database](#database)
  - [Logging, Reporting](#logging-reporting)
  - [Communication](#communication)
  - [Hosts and Access](#hosts-and-access)
  - [Test Plan](#test-plan)
    - [Logging into the web UI](#logging-into-the-web-ui)
    - [Pulling an image from Harbor](#pulling-an-image-from-harbor)
  - [Solutions for Common Issues](#solutions-for-common-issues)
    - [Error logging into website](#error-logging-into-website)
    - [Harbor isn't running](#harbor-isnt-running)
    - [Database issues](#database-issues)
  - [Disaster Recovery (DR), Continuity of Operations (COOP)](#disaster-recovery-dr-continuity-of-operations-coop)
    - [DR](#dr)
    - [COOP](#coop)
  - [Support Staff](#support-staff)
- [Useful Links](#useful-links)
## Purpose of Service

This service hosts container artifacts such as container images and helm charts. Think of it as a locally hosted Dockerhub.

These were previously hosted in Nexus, but were all migrated to Harbor in February 2022.

Artifacts are currently stored in AWS S3, in SWE's general prod account.

### Users
**SWE**
* Developers – pull from this in their local development environments, and 
* GitLab – CI/CD pipelines may also pull images from Harbor
* Kubernetes – clusters will pull images from Harbor

The future intention is to have this be a university-wide service, rather than limited to only SWE.

## Scope of Service

* Is the source of truth for custom container images, such as SWE's microservice applications
* CI/CD pipelines will fail to deploy if Harbor is not working
* Kubernetes may not be able to pull images required for pods/deployments to run, especially newer versions of deployments

In other words, it is critical to SWE's workflow and application deployments.

## Service Support

We currently get notified via Slack by the SWE team if there are any issues with Harbor.

This service may not be in ServiceNow yet.


## Monitoring and Alerting

There is currently no known monitoring for this service. Ideally, it will be monitored by Nagios and/or Grafana, and Splunk.


### Database
The Harbor database runs on PostgreSQL, which runs separately in a separate namespace called `harbor-db` in the k8s util cluster.
This is handled by the Zalando Postgres operator.

Paul Snelick started on creating some Postgres dashboards in Grafana. This may be useful since Harbor uses a Postgres database.
* https://grafana.psu.edu/d/000000100/postgresql-database?orgId=1&refresh=10s
* https://grafana.psu.edu/d/zqdIyvHnk/pg-ha-testing?orgId=1&refresh=30s

> TODO: Create a Grafana dashboard for Harbor

However, as of May 2022, the SWE DBAs are in the process of migrating from the Zalando Postgres databases (pod-based) to the on-prem Postgres clusters, in preparation for moving the Postgres databases to AWS.

## Logging, Reporting

The logs are currently stored in the pods themselves.

TODO: Check if they are going to Splunk (and make sure they are if not)

## Communication

We currently get notified via Slack by the SWE team if there are any issues with Harbor.

## Hosts and Access

https://registry.psu.edu

Access works via OIDC.

See *Error logging into website* below for troubleshooting login issues.

## Test Plan

### Logging into the web UI
Go to https://registry.psu.edu


### Pulling an image from Harbor
Assuming that you've [logged into Harbor](https://git.psu.edu/swe-admin/swe-site/-/wikis/Harbor:-Setting-up-local-docker-environment) already, you can try pulling a Harbor-hosted image from your workstation:

```shell
foo@bar:~$ docker pull registry.psu.edu/shared/flyway:7.0
```

Or in a k8s cluster:
```shell
foo@bar:~$ k run --image=registry.psu.edu/shared/flyway:7.0 flyway --rm -i --tty -- /bin/sh
```

## Solutions for Common Issues

### Error logging into website
If you try to login to the website, and receive a "Core service is not available" error like this:

![](./screenshots/harbor-not-available.png)

Then check the `harbor-core` pods in the cluster. This may also indicate a possible issue with the database (perhaps it ran out of space).

See *Database issues* below for more details.

### Harbor isn't running
1. Check that pods are healthy
2. Check that the database pods are running

Regardless, check the pod logs

TODO: Add command to view pod logs

### Database issues
Exec into one of the database pods and run "patronictl list" for a status.  

When it was unhappy before:
```shell
+ Cluster: acid-harbor-db (7012702427184025681) ------------+----+-----------+
| Member           | Host          | Role    | State        | TL | Lag in MB |
+------------------+---------------+---------+--------------+----+-----------+
| acid-harbor-db-0 | 10.233.110.69 | Replica | start failed |    |   unknown |
| acid-harbor-db-1 | 10.233.119.51 | Leader  | running      | 37 |           |
+------------------+---------------+---------+--------------+----+-----------+
```

Happy:
```shell
root@acid-harbor-db-1:/home/postgres# patronictl list
+ Cluster: acid-harbor-db (7012702427184025681) -------+----+-----------+
| Member           | Host          | Role    | State   | TL | Lag in MB |
+------------------+---------------+---------+---------+----+-----------+
| acid-harbor-db-0 | 10.233.110.69 | Replica | running | 37 |         0 |
| acid-harbor-db-1 | 10.233.119.51 | Leader  | running | 37 |           |
+------------------+---------------+---------+---------+----+-----------+
```

TODO: Add command to quickly exec into the pod

NOTE: The database can be copied. See https://git.psu.edu/k8s/flux/flux-util-prod-a/-/merge_requests/13
## Disaster Recovery (DR), Continuity of Operations (COOP)

External Docs: [How to backup and restore harbor](https://goharbor.io/docs/main/administration/backup-restore)

### DR
- What are the disaster recovery steps?
- What's the high level design for high availability and recovering from disaster as quickly as possible?

### COOP
- What are the continuity of operations tests? How do you simulate a failure that would trigger and test the failover components will function as intended?
- How often are the COOP tests performed?
- Where are the test results posted?

## Support Staff

Primary/lead for service: FirstName LastName, userid@psu.edu

Backup person: FirstName LastName, userid@psu.edu

# Useful Links
https://kubernetes.io/docs/concepts/storage/storage-classes/#allow-volume-expansion
