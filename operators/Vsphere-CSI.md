# vSphere CSI

- [vSphere CSI](#vsphere-csi)
- [About](#about)
  - [Documentation](#documentation)
  - [Components](#components)
      - [vsphere-csi-controller](#vsphere-csi-controller)
      - [vsphere-csi-node](#vsphere-csi-node)
- [Dependencies](#dependencies)
  - [vCenter](#vcenter)
- [Prerequisites](#prerequisites)
- [Our Environment](#our-environment)
  - [Regions and Zones (Topology Setup)](#regions-and-zones-topology-setup)
    - [Region: TR (Tower Road)](#region-tr-tower-road)
      - [Old zones](#old-zones)
      - [New zones](#new-zones)
    - [Region: UTC (Hershey)](#region-utc-hershey)
  - [Repositories](#repositories)
    - [Helm Charts](#helm-charts)
    - [Flux Git Repos](#flux-git-repos)
  - [Storage Classes](#storage-classes)
- [Monitoring, Notifications, Logs](#monitoring-notifications-logs)
  - [Logging](#logging)
- [Maintenance](#maintenance)
  - [Duties](#duties)
  - [Upgrades](#upgrades)
    - [Which version to use?](#which-version-to-use)
    - [Release Notes](#release-notes)
    - [Making helm chart changes](#making-helm-chart-changes)
      - [Determining container image versions to use](#determining-container-image-versions-to-use)
  - [Troubleshooting](#troubleshooting)
    - [Getting a list of persistent volumes to VMDK mappings in the vSAN](#getting-a-list-of-persistent-volumes-to-vmdk-mappings-in-the-vsan)
    - [Orphaned volumes](#orphaned-volumes)
    - [Storage vMotion](#storage-vmotion)
  - [Test Plan](#test-plan)
    - [Ensure that existing volumes can still be bound](#ensure-that-existing-volumes-can-still-be-bound)
    - [Ensure that new volumes can be bound](#ensure-that-new-volumes-can-be-bound)
  - [History](#history)
    - [k8s/vmware HCI migration 2024](#k8svmware-hci-migration-2024)
      - [Old Datastores](#old-datastores)
      - [New Datastores](#new-datastores)
- [References](#references)


# About
The vSphere CSI driver allows container persistent volumes to be provisioned directly on the vSAN (a virtual storage area network).
It also syncs configurations between vSphere CNS and Kubernetes objects: A PVC dictates which and how a PV is connected to a POD, were the PV contains (a reference to) the actual storage.


![diagram](./screenshots/vsphere/diagram.png)

```
For the dynamic creation of PVs a StorageClass policy is conducted, which defines the underlying storage system:
In the case of vSphere CSI, a StorageClass policy is created which is configured with vSphere CSI driver, a reference to a VSAN datastore or Virtual Volume (VVOL) and reference to the vSphere Storage Profile.
```

It works in tangent with [vSphere CPI (Cloud Provider Interface)](https://github.com/kubernetes/cloud-provider-vsphere).

## Documentation
See [https://docs.vmware.com/en/VMware-vSphere-Container-Storage-Plug-in/index.html](https://docs.vmware.com/en/VMware-vSphere-Container-Storage-Plug-in/index.html) for documentation.

## Components
All vSphere CSI components run in the `kube-system` namespace in each cluster.

There are two main pod types:
1. vsphere-csi-controller
2. vsphere-csi-node

See the documentation above for more information on each component/container.

#### vsphere-csi-controller
This runs as a deployment only on the master nodes.

Components/containers:
- `vsphere-csi-controller`
- `csi-attacher`
- `csi-resizer`
- `liveness-probe`
- `vsphere-syncer`
- `csi-provisioner`

#### vsphere-csi-node
This runs as a daemonset, so there is one on each every node in the cluster.

Components/containers:
- `vsphere-csi-node`
- `node-driver-registrar`
- `liveness-probe`

# Dependencies
- virtualCenter (vCenter): currently `s8-tr-w01vc01.blue.psu.edu` in all environments.

## vCenter
Each k8s cluster has different credentials for authenticating to vCenter. This configuration is set in the `config` section of the [vSphere CSI helm chart](https://git.psu.edu/k8s/helm/vsphere-csi/-/blob/master/values.yaml?ref_type=heads#L4).

# Prerequisites
For vSphere CSI to work, it must meet the following prerequisites:

- Access to virtualcenter (see above) 
  - A tag named `k8s-region` set on the "University_Park" datacenter object in vcenter, e.g. `TR`
  - A tag named `k8s-zone` set on the cluster object in vcenter, e.g. `UP2`
 

# Our Environment
vSphere CSI is closely tied to vCenter, which is managed by the Virtualization team. 

## Regions and Zones (Topology Setup)
The Virtualization team has multiple zones/clusters in two different "regions". This is important to our setup, which is topology-enabled and therefore utilizes these different zones and regions.

As of 2024, they are in the process of migrating clusters to new zones within the regions:
> Virtualization team: "Zone-A is moving to UP2 and then Zone-B will be moving to UP1.  Zone-C will go where we can make it fit

### Region: TR (Tower Road)
This is the main datacenter.

#### Old zones
Old zones/clusters within this region:

| Zone | Storage Class              | Storage Policy               |
|------|----------------------------|------------------------------|
| A    | zone-a-vsan-mirroring-ftt  | vSAN-Mirroring-FTT1 (Raid-1) |
| A    | zone-a-vsan-ec-ftt2        | vSAN-EC-FTT2 (Raid-6)        |
| A    | zone-a-vsan-ec-ftt         | vSAN-EC-FTT1 (Raid-5)        |
| B    | zone-b-vsan-mirroring-ftt1 | vSAN-Mirroring-FTT1 (Raid-1) |
| B    | zone-b-vsan-ec-ftt2        | vSAN-EC-FTT2 (Raid-6)        |
| B    | zone-b-vsan-ec-ftt1        | vSAN-EC-FTT1 (Raid-5)        |

#### New zones
New zones/clusters within this region:

| Zone | Storage Class | Storage Policy                  |
|------|---------------|---------------------------------|
| UP1  | up1-vsan-esa  | vSAN ESA Default Policy - RAID6 |
| UP2  | up2-vsan-esa  | vSAN ESA Default Policy - RAID6 |

`vSAN ESA Default Policy - RAID6` is the default policy used everywhere in the new zones.

### Region: UTC (Hershey)
This is the backup/DR datacenter.

New zones/clusters within this region:
- HY3
- HY4

## Repositories

### Helm Charts
- https://git.psu.edu/k8s/helm/vsphere-csi

### Flux Git Repos
vSphere CSI is configured as a Flux helm release at the following repositories:
- [Dev](https://git.psu.edu/k8s/flux/v2/flux-dev/-/blob/main/infrastructure/base/controllers/vsphere/csi/vsphere-csi-hr.yaml)
- [QA](https://git.psu.edu/k8s/flux/v2/flux-qa/-/blob/main/infrastructure/base/controllers/vsphere/csi/vsphere-csi-hr.yaml)
- [Prod](https://git.psu.edu/k8s/flux/v2/flux-prod/-/blob/main/infrastructure/base/controllers/vsphere/csi/vsphere-csi-hr.yaml)
- [Util-Prod](https://git.psu.edu/k8s/flux/v2/flux-util-prod-a/-/blob/main/infrastructure/base/controllers/vsphere/csi/vsphere-csi-hr.yaml)
 
## Storage Classes
Storage provisioned by vSphere CSI is used by many different workloads. Each one uses a storage class based on different needs, and uses a storage policy (defined in vSphere).

However, they are only enforced at provision time.

> NOTE: Node topology labels should be left untouched (e.g. `failure-domain.beta.kubernetes.io/zone=zone-B)` for old storage classes to use. New node topology labels for new storage classes should be additionally applied (e.g. `topology.csi.vmware.com/k8s-zone=UP2`) via vsphere CSI controller


# Monitoring, Notifications, Logs

## Logging
**TODO:** How do we find the logs for this service.  For example, link to Splunk search, commands to get logs etc.

In Splunk, use this query:

```
index=eit_k8s_dev sourcetype="swe-k8s:vsphere-syncer"
```

to see messages like this:
```
{"level":"info","time":"2024-09-18T15:46:18.676705278Z","caller":"vsphere/virtualmachine.go:443","msg":"Found category: k8s-zone for object ClusterComputeResource:domain-c5917559 with tag: UP2"}
{"level":"info","time":"2024-09-18T15:46:18.702778565Z","caller":"vsphere/virtualmachine.go:443","msg":"Found category: k8s-region for object Datacenter:datacenter-2 with tag: TR"}
```


# Maintenance
## Duties
The AppPlatforms k8s team is responsible for ensuring this controller is operating.

## Upgrades
The helm chart needs to be upgraded, which means updating the values in the HelmRelease in the Flux repository.

However, there is no official helm chart for the `vsphere-csi-driver`, so we must manually maintain our own [helm chart](https://git.psu.edu/k8s/helm/vsphere-csi) that backports the vanilla manifests provided in `Deployment Files` section of the [Release Notes](https://docs.vmware.com/en/VMware-vSphere-Container-Storage-Plug-in/3.0/rn/vmware-vsphere-container-storage-plugin-30-release-notes/index.html) (they ultimately live in GitHub).

### Which version to use?
There are multiple variables in play that determine which version of vSphere CSI (a.k.a vSphere Container Storage Plug-in) to use:
1. The vSphere version that the Virtualization team is using
2. Kubernetes version
   * The Kubernetes version our cluster is currently on
   * The Minimum Kubernetes Release supported by the CSI driver version
   * The Maximum Kubernetes Release supported by the CSI driver version
3. The EOL Date of the CSI driver version

All of these requirements must be considered when selecting a version to use.

See https://docs.vmware.com/en/VMware-vSphere-Container-Storage-Plug-in/3.0/vmware-vsphere-csp-getting-started/GUID-D4AAD99E-9128-40CE-B89C-AD451DA8379D.html for a compatibility matrix to help with your decision.

As of September 2024, the Virtualization team is running vSphere ESXi, 8.0.3, 24022510.

### Release Notes
The [vSphere CSI release notes](https://docs.vmware.com/en/VMware-vSphere-Container-Storage-Plug-in/3.0/rn/vmware-vsphere-container-storage-plugin-30-release-notes/index.html) provides the following information needed making upgrades:
- Minimum/maximum suported Kubernetes version
- Sidecar container versions (needed for making helm chart changes below)
- New features
- Known/resolved issues

### Making helm chart changes


#### Determining container image versions to use
The helm chart needs to be updated with the specific container image versions.

https://docs.vmware.com/en/VMware-vSphere-Container-Storage-Plug-in/3.0/rn/vmware-vsphere-container-storage-plugin-30-release-notes/index.html#vSphere%20Container%20Storage%20Plug-in%203.0.x-Kubernetes%20Releases

## Troubleshooting

### Getting a list of persistent volumes to VMDK mappings in the vSAN
The Virtualization team can provide a CSV export of volumes in a given k8s cluster. The CSV will show us where the VMDKs are stored.

Example:

| Name 	| VM Name 	| CapacityGB 	| Datastore 	| EntityType 	| KubernetesClusterId 	| Namespace 	| Label 	| Path 	|
|---	|---	|---	|---	|---	|---	|---	|---	|---	|
| pvc-7c18e13d-bb98-4f5b-9411-fe77b6ed4bc0 	| cost-analyzer cost-analyzer-7466b5fdfb-rg889 pvc-1772a45b-beb3-4534-91a1-1bd205b3dba9 	| 32 	| A-vsanDatastore 	| Pod PersistentVolumeClaim PersistentVolume 	| k8s-dev k8s-dev k8s-dev 	| kubecost kubecost 	| System.Collections.Hashtable 	| [A-vsanDatastore] 26b0b15e-babb-1e3c-846b-e4434ba6c800/_007c/065e9bcbe2be469a8e8f6cf157378fcd.vmdk 	|


Speak with David Gatto on the Virtualization team to obtain an export.

### Orphaned volumes
There are sometimes orphaned volumes in the vSAN. This happens when a persistent volume loses association with it's pod/persistent volume claim for some reason. For example, during disaster recovery failovers.

A k8s solution exists called [cns-manager](https://github.com/vmware-samples/cloud-native-storage-self-service-manager) that essentially connects to vCenter:
```
CNS Manager is a diagnostic and self-service tool that helps detect and auto-remediate some of the known issues in storage control plane in vCenter. It also provides certain table stake features, such as svMotion and datastore decomission to complement the Cloud Native Storage solution offered in vCenter. CNS Manager exposes APIs that can be invoked by authorized users to detect issues.
```

However, the deployment method for this solution is non-standard and is therefore difficult to deploy and maintain. 
 
The Virtualization team is able to perform remediation of orphaned volumes directly in vCenter. It looks like this:

![container volumes](./screenshots/vsphere/vcenter-container-volumes.png)

### Storage vMotion
Looking at this page: https://docs.vmware.com/en/VMware-vSphere-Container-Storage-Plug-in/3.0/vmware-vsphere-csp-getting-started/GUID-5B7955AA-E720-4C73-8330-1C34A0B054B3.html. It says:
> Storage vMotion is possible for vSphere CSI and supported directly with vSphere Client from vSphere 7.0 Update 3 and vSphere 8.0 Update 2 onwards
vSphere Functionality Supported by vSphere Container Storage Plug-in
vSphere Container Storage Plug-in supports multiple vSphere features. However, certain limitations apply.
 

## Test Plan

### Ensure that existing volumes can still be bound

### Ensure that new volumes can be bound
They need to go into the correct region/zone.

## History

### k8s/vmware HCI migration 2024
In September 2024, the Virtualization team will be moving servers and storage from old zones to new zones in each region.

It is a cluster-to-cluster migration, which is not directly supported by vSphere. However, the Virtualization team used an NFS as a "bridge" between the old cluster and the new cluster vSANs, which works. The data store is called `vm-isos`.

The overall migration process for each cluster is:

| Step 	| Virtualization team tasks 	| Virtualization team checks 	| k8s team tasks 	| k8s team checks 	| Notes 	|
|---	|---	|---	|---	|---	|---	|
| 1 	| - vMotion all servers from a given environment/cluster (in Zone A/B) to the new environment 	| - All containers for a given environment/cluster are running in the new cluster	<br/>  - All existing volumes for a given environment/cluster are no longer in the old zones | None 	| - Existing workloads with persistent volumes are still running and can continue to run when workloads are restarted 	| Virtualization team didn't take long because there were only ~20 container volumes for the dev cluster, but it is a manual process to move each container volume and unfortunately, it cannot be automated and only 1 can be migrated at a time. This step also migrates the storage attached to each server. /
| 2 	| None	| - All containers for a given environment/cluster are running in the new cluster  <br/>  - All existing volumes for a given environment/cluster are no longer in the old zones 	| - Enable new StorageClasses in the new cluster <br/> - Restart the`vsphere-csi-controller` deployment and `vsphere-csi-node` daemonset (in that order). Examples: [1](https://git.psu.edu/k8s/flux/v2/flux-qa/-/merge_requests/145), [2](https://git.psu.edu/k8s/flux/v2/flux-qa/-/merge_requests/146)	| - Existing workloads with persistent volumes are still running and can continue to run when workloads are restarted  <br/> - New workloads using the new StorageClasses can be provisioned 	| The old StorageClasses still need to exist for workloads on-prem using the old StorageClasses, until all StorageClasses have been migrated over to the new ones.  The StorageClasses only affect new volumes at provisioning time and have no effect on existing volumes, other than needing to be present in the configuration.  <br/><br/>   However, any new workloads that provision storage are expected to use the new StorageClasses going forward. <br/><br/> NOTE: Node topology labels should be left untouched (e.g. `failure-domain.beta.kubernetes.io/zone=zone-B)` for old storage classes to use. New node topology labels for new storage classes should be additionally applied (e.g. `topology.csi.vmware.com/k8s-zone=UP2`) via vsphere CSI controller

> In each step, checks are expected to be done after all tasks have been completed


#### Old Datastores
- A-vsanDatastore
- B-vsanDatastore

#### New Datastores
- UP2-vsanDatastore
- UP1-vsanDatastore

# References
- https://cloud-provider-vsphere.sigs.k8s.io/