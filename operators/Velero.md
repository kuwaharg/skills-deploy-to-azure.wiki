# Velero
[[_TOC_]]

# About
Velero is an open source tool to safely backup and restore, perform disaster recovery, and migrate Kubernetes cluster resources and persistent volumes.

## Documentation
**TODO:** Links to internal/external documentation to the operator/service, such as vendor docs, meeting notes, videos, etc. that may be helpful for the reader.

[Official Website](https://velero.io)


### External Docs
Other peoples pages that might be helpful
- https://www.ergton.com/velero-pvc-only-restore.html

# Our Environment

## Deployment
The velero operator is installed on each cluster with a `storage-location` on AWS for backups.  See  

**TODO:** Overall, where is operator/service is deployed. For example, which clusters, servers, etc.

To backup a 

## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components
An velero operator is installed in each cluster.  Each pod in the cluster has a `rustic` pods which is part of the demonset to backup PVCs.

Backups for cluster wide PVC's are stored in an S3 bucket in AWS.  These buckets and users were setup using terraform.

| Cluster | AWS Account | S3 Bucket | IAM User |
|---------|-------------|-----------|-------------------------------------------------|
| Prod | psu-up-psit-apppl-contain-srv | psu-up-psit-apppl-contain-srv-velero | velero-s3-user | 
| Util-Prod | psu-up-psit-apppl-contain-srv | psu-up-psit-apppl-contain-srv-velero | velero-s3-user | 
| Q/A | psu-up-psit-apppl-contain-srv-qa | psu-up-psit-apppl-contain-srv-qa-velero | velero-s3-user | 

For SWE's Namespaces, their data is backed up into their own S3 Buckets:
| Cluster | AWS Account | S3 Bucket | IAM User |
|---------|-------------|-----------|-------------------------------------------------|
| Prod | psu-aws-up-swe-gen-prod | psu-swe-prod1-velero-prod | velero-s3-user | 
| Q/A | psu-aws-up-swe-gen-dev | psu-swe-dev-velero | velero-s3-user | 

### Ransomware
For ransomware protections, each S3 bucket has the following enabled:
* Bucket versioning 
* Server-side encryption with AWS Key Management Service keys (SSE-KMS)

## Dependencies
- AWS S3 buckes (See above)

## Repositories
### Flux Repos
The configuration and backup schedules for velero is located in the `velero` folder of their respective cluster's flux repo.

* Prod
  * [Velero Base](https://git.psu.edu/k8s/flux/v2/flux-prod/-/tree/main/infrastructure/base/controllers/velero?ref_type=heads)
  * [Velero Prod](https://git.psu.edu/k8s/flux/v2/flux-prod/-/tree/main/infrastructure/prod/controllers/velero?ref_type=heads)
  * [Velero Prod-DR](https://git.psu.edu/k8s/flux/v2/flux-prod/-/tree/main/infrastructure/prod-dr/controllers/velero?ref_type=heads)
* Util
  * [Velero Base](https://git.psu.edu/k8s/flux/v2/flux-util-prod-a/-/tree/main/infrastructure/base/controllers/velero?ref_type=heads)
  * [Velero Util](https://git.psu.edu/k8s/flux/v2/flux-util-prod-a/-/tree/main/infrastructure/util-prod/controllers/velero?ref_type=heads)
  * [Velero Util-DR](https://git.psu.edu/k8s/flux/v2/flux-util-prod-a/-/tree/main/infrastructure/util-dr/controllers/velero?ref_type=heads)
* QA
  * [Velero Base](https://git.psu.edu/k8s/flux/v2/flux-qa/-/tree/main/infrastructure/base/controllers/velero?ref_type=heads)
  * [Velero QA](https://git.psu.edu/k8s/flux/v2/flux-qa/-/tree/main/infrastructure/qa/controllers/velero?ref_type=heads)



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
## Preparation
Install the `velero` command-line interface by [following these directions](https://velero.io/docs/main/basic-install/#install-the-cli)

## Manually backing something up

Backup everything in the namespace:
```sh
velero backup create <backup name> --include-namespaces <namespace> --default-volumes-to-restic --storage-location aws --wait
```

See the results of your backup:
```sh
velero backup describe <backup name>
```

See more details of your backup:
```sh
velero backup describe <backup name> --details
```

Logs of the backup:
```sh
velero backup logs <backup name>
```

## Manually restore something
Get a list of backups available:
```sh
velero get backup
```

Example:
```sh
NAME        STATUS      ERRORS   WARNINGS   CREATED                         EXPIRES   STORAGE LOCATION   SELECTOR
test-app    Completed   0        0          2022-11-14 15:56:42 -0500 EST   29d       aws                <none>
test-app2   Completed   0        0          2022-11-14 16:19:13 -0500 EST   29d       aws                <none>
test-app3   Completed   0        0          2022-11-14 16:23:09 -0500 EST   29d       aws                <none>
```

Restore everything from backup:
```sh
velero restore create --from-backup <backup name> --restore-volumes=true --wait
```

List backups that have been restored
```sh
velero restore get
```
Example results:
```sh
NAME                      BACKUP     STATUS      STARTED                         COMPLETED                       ERRORS   WARNINGS   CREATED                         SELECTOR
test-app-20221114160059   test-app   Completed   2022-11-14 16:00:59 -0500 EST   2022-11-14 16:01:32 -0500 EST   0        2          2022-11-14 16:00:59 -0500 EST   <none>
```

List details of the restored backup
```sh
velero restore describe <name of restore> --details
```

# Maintenance
## Duties
**TODO:** Outline what teams/people are responsible for the care and feeding for the operator/service components.

## Upgrades
Follow the regular process for upgrading helm charts by reviewing the operator release notes and changes to the helm chart.

## Tasks

### Periodicly review backups
It is a good idea to review backups to ensure they are sucessful.  
Get a list of backups available:
```sh
velero get backup
```

### Scheduling Backups
Each scheduled backup is controled by an YAML files in the velero directory.  They are typically named `schedule-<name>.yaml`.  These files instruct velero what to back up, when in a cron format, and how long to retain the backup (ttl).

Example of a schedule that backups everything in the `kubecost` namespace to the `aws` storage location and retains the backup for 72 hours:
```sh
apiVersion: velero.io/v1
kind: Schedule
metadata:
  name: backup-kubecost
  namespace: velero
spec:
  schedule: '35 02 * * *'
  template:
    includedNamespaces:
    - kubecost
    snapshotVolumes: true
    storageLocation: aws
    ttl: 72h
    defaultVolumesToFileSystem: true
```
More details on creating velero schedules can be found [in Velero's Schedule API Information here](https://velero.io/docs/main/api-types/schedule/)

### Restoring a PVC
If a PVC gets detatched or missing, and you have a backup.  Here is the process on restoring it.

1. Verify you have a backup and identify its name
  - `velero get backups`
1. Delete the deployment of the service using the PVC
  - `kubectl delete deploy -n <namespace> <deployment names>`
1. Restore the backup, note the name of the restore once it is completed
  - `velero restore create --from-backup <backup name> --restore-volumes=true --wait`
1. Confirm the restore has recreated the PVC
  - `velero vestore describe <name of restore> --details`

The Velero configuration for the DR clusters include a `RestoreItemAction` file that will translate the storage class of a volume on prod to a storage class on DR.

Example: [Production DR Cluster](https://git.psu.edu/k8s/flux/v2/flux-prod/-/blob/main/infrastructure/prod-dr/controllers/velero/change-storage-class-config-prod.yaml?ref_type=heads)

## Troubleshooting
### Backup Logs
You can look at a backup's logs with the following command:
```sh
velero backup logs <backup name>
```

### Velero (or a pod it was backing up) restarted during a backup and the backup is stuck InProgress
Velero cannot resume backups that were interrupted. Backups stuck in the InProgress phase can be deleted with `kubectl delete backup <name> -n <velero-namespace>`. Backups in the InProgress phase have not uploaded any files to object storage.

### Debugging Restores
Velero has information on debuging restores [in their documentation](https://velero.io/docs/main/debugging-restores/)

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.

