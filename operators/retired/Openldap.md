# OpenLDAP / Fortress
- [OpenLDAP / Fortress](#openldap--fortress)
- [About](#about)
  - [Documentation](#documentation)
- [Our Environment](#our-environment)
  - [Deployment](#deployment)
  - [Access](#access)
  - [Components](#components)
  - [Dependencies](#dependencies)
  - [Repositories](#repositories)
- [Communication](#communication)
- [Monitoring, Notifications, Logs](#monitoring-notifications-logs)
  - [Monitoring](#monitoring)
  - [Notifications](#notifications)
  - [Logging](#logging)
- [Maintenance](#maintenance)
  - [Duties](#duties)
  - [Upgrades](#upgrades)
  - [Tasks](#tasks)
    - [Password changes](#password-changes)
    - [LDIF Backup and Restore](#ldif-backup-and-restore)
  - [Troubleshooting](#troubleshooting)
    - [Debug pod](#debug-pod)
    - ['Too many open files' message](#too-many-open-files-message)
      - [Checking current open files](#checking-current-open-files)
  - [Test Plan](#test-plan)


# About
[Fortress](https://directory.apache.org/fortress/overview.html) is an Apache open source project that provides RBAC features that runs on an [OpenLDAP](https://www.openldap.org/) based LDAP server using custom schema.

SWE applications consult a REST service provided by a Kubernetes "fortress-service" Service, a SWE authored containerized Java application, for all RBAC controls.  This fortress Service consults a multi-master pair of OpenLDAP servers using names based on the pattern "ft_tier_" (e.g. Service: ftprod-svc, ftprod; pods: ftprod-0, ftprod-1; similar for ftaccept and ftdev).

Each cluster runs its own Fortress (prod, prod-dr, accept, swe dev, k8s team dev).  Note that the k8s-qa cluster contains both the swe-acceptance and swe-develop contexts and share one "openldap" namespace; the acceptance and dev environments use separate openldap clusters identified by ftaccept vs ftdev names.

| Cluster | Context | Namespace | Services | Pods | Data Directory Information Tree (DIT) base DN |
|-|-|-|-|-|-|
| dev | swe-dev | openldap | ftprod, ftprod-svc | ftprod-0, ftprod-1 | dc=ft-prod,dc=ais,dc=psu,dc=edu |
| QA | swe-develop | openldap | ftdev, ftdev-svc | ftdev-0, ftdev-1 | dc=ft-dev,dc=ais,dc=psu,dc=edu |
| QA | swe-acceptance | openldap | ftaccept, ftaccept-svc | ftaccept-0, ftaccept-1 | dc=ft-accept,dc=ais,dc=psu,dc=edu |
| prod | swe-production | openldap | ftprod, ftprod-svc | ftprod-0, ftprod-1 | dc=ft-prod,dc=ais,dc=psu,dc=edu |
| DR | swe-production-dr | openldap | ftprod, ftprod-svc | ftprod-0, ftprod-1 | dc=ft-prod,dc=ais,dc=psu,dc=edu |

## Documentation
AppPI/SWE Service Discussion:
- Recording: https://psu.mediaspace.kaltura.com/media/SWE+Fortress+++OpenLDAP+Service/1_autjvk41
- Meeting Notes: https://pennstateoffice365.sharepoint.com/:w:/s/EITInfrastructureWebAppsTeam/EUNp7A2an-9DgHtrHDeNyBYBn_FbBSHuFNCBI0UvJ6kuuw?e=7T7Z34
- See k8s team procedures and supplemental docs under [Openldap.d/](Openldap.d/).

Software Engineering Wiki:
- To be identified

# Our Environment

## Deployment
OpenLDAP and Fortress is deployed in the `swe-acceptance` and `swe-production` clusters.

## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components
- Library that tracks RBAC
- Services:
    - Fortress - REST service
    - Oauth

## Dependencies
**TODO:** What services are dependent on this operator/services

## Repositories
Helm Charts:
- https://git.psu.edu/k8s/helm/fortress-openldap

Flux:
- Q/A: https://git.psu.edu/k8s/flux/flux-qa/-/tree/master/flux/openldap 
- Prod: https://git.psu.edu/k8s/flux-prod/-/tree/master/flux/openldap 

Docker File: 
- https://git.psu.edu/ais-swe/docker/openldap-cluster/-/tree/master
    - OpenLDAP Version Definition: https://git.psu.edu/ais-swe/docker/openldap-cluster/-/blob/master/Dockerfile#L5

Code Repos:
- https://git.psu.edu/swe-golang/fortressaudit/-/blob/master/cmd/exportpermissions.go 
- https://git.psu.edu/syseng-linux/ft-openldap 
- https://git.psu.edu/k8s/helm/fortress-openldap 
- https://git.psu.edu/ais-swe/fortress-service 
- https://git.psu.edu/swe-golang/fortressgrpc 

Registry:
- https://registry.psu.edu/harbor/projects/39/helm-charts/openldap-cluster/versions

# Communication
- Slack: psu-software [k8s channel](https://psu-software.slack.com/archives/CJEV03EVC)
- Teams: AppPI k8s channel

# Monitoring, Notifications, Logs
## Monitoring
**TODO:** List/links how the operator/service is monitor (nagios, splunk, grafana, etc)

- Fortress health checks are monitored with Nagios

## Notifications
- [#Alerts](https://psu-software.slack.com/archives/CH13R8VRC) channel in psu-software slack gets notifications from nagios.

## Logging
Splunk logs:
- **TODO:** Link to splunk search to view logs needed

# Maintenance
## Duties
- Infrastructure - AppPI Team
    - Upgrades to OpenLDAP and some schema changes.
- Software Engineering
    - Any other code changes

## Upgrades
**TODO:** How to upgrade the operator/service

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.
### Password changes
There are various ways to change a password for an OpenLDAP account. The example below demonstrates changing the password for the account `cn=fortress-service,ou=DSA,dc=ft-dev,dc=ais,dc=psu,dc=edu` using the admin account.

```sh
# Change password
ldappasswd -H ldap://ftdev-svc.openldap -x -D "cn=admin,dc=ft-dev,dc=ais,dc=psu,dc=edu" -W -S "cn=fortress-service,ou=DSA,dc=ft-dev,dc=ais,dc=psu,dc=edu"

New password: 
Re-enter new password: 
Enter LDAP Password: # This will be the admin password, i.e. cn=admin,dc=ft-dev,dc=ais,dc=psu,dc=edu

# Verify that the new password works
ldapsearch -H ldap://ftdev-svc.openldap -b ou=Config,dc=ft-dev,dc=ais,dc=psu,dc=edu -D cn=fortress-service,ou=DSA,dc=ft-dev,dc=ais,dc=psu,dc=edu -w ENTERPASSWORDHERE
```

### LDIF Backup and Restore
See [Openldap.d/openldap-ldif-backup-and-restore.md](Openldap.d/openldap-ldif-backup-and-restore.md)

## Troubleshooting
### Debug pod
It may be helpful to run a debug pod that connects alongside running OpenLDAP/Fortress pods. See the pod YAML below.

<details>
  <summary>pod YAML</summary>
  
  Apply this using a command like this:
  ```sh
  kubectl apply -f ftdebug.yaml
  ```

  When done, remove it using a command like this:
  ```sh
  kubectl delete -f ftdebug.yaml
  ```

  ```yaml
  ---
  apiVersion: v1  
  kind: Pod  
  metadata:  
    name: ftprod-0-debug-pod
    namespace: openldap
  spec:  
      containers:  
      - name: ftprod-debug
        command: ["/bin/sh"]
        args: ["-c", "while true; do echo Infinite loop for troubleshooting and shell access; sleep 60;done"]
        image: alpine:3.19  
        volumeMounts:  
          # Mount the backups (generated by a cronjob)
          - mountPath: "/backups"
            name: ldap-backup-vol
          # Mount the ftprod-0 data volume
          - mountPath: "/usr/local/openldap/ftprod-0/var/lib/openldap-data"
            name: data-ftprod-0
  #          subPath: data
      volumes:
      - name: ldap-backup-vol
        persistentVolumeClaim:  
          claimName: ftprod-bk
      - name: data-ftprod-0
        persistentVolumeClaim:  
          claimName: data-ftprod-0
      affinity:
          # This allows the ftprod-0 data volume to be mounted concurrently while the actual openldap pod is running
          podAffinity:
            requiredDuringSchedulingIgnoredDuringExecution:
              - labelSelector:
                  matchExpressions:
                    - key: statefulset.kubernetes.io/pod-name
                      operator: In
                      values:
                        - ftprod-0
                topologyKey: kubernetes.io/hostname
  ---
  apiVersion: v1  
  kind: Pod  
  metadata:  
    name: ftprod-1-debug-pod
    namespace: openldap
  spec:  
      containers:  
      - name: ftprod-debug
        command: ["/bin/sh"]
        args: ["-c", "while true; do echo Infinite loop for troubleshooting and shell access; sleep 60;done"]
        image: alpine:3.19  
        volumeMounts:  
          - mountPath: "/backups"
            name: ldap-backup-vol
          - mountPath: "/usr/local/openldap/ftprod-1/var/lib/openldap-data"
            name: data-ftprod-1
  #          subPath: data
      volumes:  
      - name: ldap-backup-vol
        persistentVolumeClaim:  
          claimName: ftprod-bk
      - name: data-ftprod-1
        persistentVolumeClaim:  
          claimName: data-ftprod-1
      affinity:
          podAffinity:
            requiredDuringSchedulingIgnoredDuringExecution:
              - labelSelector:
                  matchExpressions:
                    - key: statefulset.kubernetes.io/pod-name
                      operator: In
                      values:
                        - ftprod-1
                topologyKey: kubernetes.io/hostname
  ```
</details>

In this Alpine Linux based pod, you can install troubleshooting tools as needed. For example:
```sh
apk add openldap-clients
```

You can run troubleshooting commands such as `ldapsearch` using this pod.

### 'Too many open files' message
If you see a log message in the OpenLDAP logs similar to the one below:
> 66297e69.1edb088c 0x7f1960ffc700 daemon: accept(6) failed errno=24 (Too many open files)

It means that there are too many connections to the OpenLDAP service. This most likely happens due to a client opening too many new connections and not closing them properly. This will effectively prevent you and others from being able to interact with slapd.

Steps to take:

1. Scale down fortress-service and fortressgrpc pods (or anything connecting to the service) down to either 1 or 0.
   * You should see the open files drop dramatically
2. Check the login credentials of the calling service
    * A bad password might be causing the client to open too many new connections

#### Checking current open files
```sh
ps auxw | grep slapd # get the pid of the OpenLDAP process (slapd)
ls -1 /proc/${PID OF SLAPD HERE}/fd | wc -l
```

The open files limit for `slapd` (OpenLDAP) is normally set to 1024. This can be adjusted using the `LDAP_NOFILES` environment variable. However, it should normally not exceed 15.



<details>
  <summary>Example of open files reaching limit</summary>

```sh
root@ftdev-0:/#  cat /proc/79/limits
Limit                     Soft Limit           Hard Limit           Units
Max cpu time              unlimited            unlimited            seconds
Max file size             unlimited            unlimited            bytes
Max data size             unlimited            unlimited            bytes
Max stack size            8388608              unlimited            bytes
Max core file size        unlimited            unlimited            bytes
Max resident set          unlimited            unlimited            bytes
Max processes             unlimited            unlimited            processes
Max open files            1024                 1024                 files

root@ftdev-0:/# ps auxw | grep openldap
openldap      79  0.0  0.1 84469328 53732 ?      Sl   09:33   0:03 /usr/local/openldap/libexec/slapd -h ldap://ftdev-0.ftdev.openldap.svc.cluster.local:389 ldaps://ftdev-0.ftdev.openldap.svc.cluster.local:636 ldapi:/// -u openldap -g openldap -d 16384
root        2505  0.0  0.0  11284  4188 ?        S    10:27   0:00 /usr/local/openldap/bin/ldapsearch -H ldap://localhost -s base -b  -x
root        2513  0.0  0.0  11284  4080 ?        S    10:29   0:00 /usr/local/openldap/bin/ldapsearch -H ldap://localhost -s base -b  -x

root@ftdev-0:/# ls -1 /proc/79/fd | wc -l
1023
```
</details>

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.
