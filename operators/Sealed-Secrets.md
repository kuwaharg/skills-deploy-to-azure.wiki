# Sealed Secrets Controller
[[_TOC_]]

# About
The Sealed Secrets Controller allows Kubernetes secrets to be stored encrypted at rest in a git repository. It provides a Custom Resource Definition (CRD) called a `SealedSecret` that can only be decrypted by the controller running in the target cluster.


## Documentation
See https://github.com/bitnami-labs/sealed-secrets for more details

# Our Environment

## Deployment
Because this controller is essential to every cluster to decrypt existing sealed secrets, it's deployed in the cluster-level Flux repo, and runs in the `kube-system` namespace. The deployment name will be called "sealed-secrets-controller".

It's deployed as a helm chart (via the Flux HelmRelease CRD). In most of our cluster Flux repos, it can be found at this path:

```sh
flux/kube-system/sealed-secrets/ss-helmrelease.yaml
```

Example: https://git.psu.edu/k8s/flux/flux-qa/-/blob/master/flux/kube-system/sealed-secrets/ss-helmrelease.yaml

It currently exists in the following clusters:
- Dev
- QA
- Prod
- Util-Prod


## Access
You will typically interact with this service using the `seals2` script. This is to encrypt data.

Then you'd put the encrypted data into one of the cluster or namespace Flux Git repositories.


## Components
### Public Key (certificate)
This controller hosts a public key (certificate) in the cluster that it runs in, which is used for the actual encryption process. This certificate is what is used to encrypt the data. It is accessed via an ingress.

If you have the `seals2` script installed on your system, you can see the URLs for all certificates:

```sh
$ egrep cert.pem `which seals2`
		cert_url=https://sealed-secrets.qa.k8s.psu.edu/v1/cert.pem
		cert_url=https://sealed-secrets.k8s.psu.edu/v1/cert.pem
		cert_url=https://sealed-secrets.dev.k8s.psu.edu/v1/cert.pem
		cert_url=https://sealed-secrets.util.k8s.psu.edu/v1/cert.pem
```

## Dependencies
For encryption, the only dependency is that there is a currently functioning ingress, so that the public key can be used to begin the encryption process.
For decryption, there are no dependencies.

## Repositories

### Helm Charts
- https://github.com/bitnami-labs/sealed-secrets/

### Flux Git Repos
- [QA](https://git.psu.edu/k8s/flux/flux-qa/-/blob/master/flux/kube-system/sealed-secrets/ss-helmrelease.yaml)
- [Prod](https://git.psu.edu/k8s/flux-prod/-/blob/master/flux/kube-system/sealed-secrets/ss-helmrelease.yaml)
yaml)
- [Util-Prod](https://git.psu.edu/k8s/flux/flux-util-prod-a/-/blob/master/kube-system/sealed-secrets/ss-helmrelease.yaml)
 

# Communication
SWE will notify us with questions or to seal secrets for their application deployments.

# Monitoring, Notifications, Logs
## Monitoring
**TODO:** List/links how the operator/service is monitor (nagios, splunk, grafana, etc)

## Notifications
**TODO:** List how we are notified when something goes wrong and what channels it uses for those notifications (slack, teams, etc.)

## Logging
**TODO:** How do we find the logs for this service.  For example, link to Splunk search, commands to get logs etc.

# Useful Commands

## How to seal a secret for deployment
Check out this [how-to documentation on sealing a secret](../kubernetes/HOWTO.SealSecrets.md)

# Maintenance
## Duties
The AppPlatforms k8s team is responsible for ensuring this controller is operating.

## Upgrades
The helm chart needs to be upgraded, which means updating the values in the HelmRelease in the Flux repository.

However, because helm chart values can change overtime, you'll want to make sure that the configuration keys and values actually match up.

### Checking helm chart value changes
Add the repository (if you haven't already done so). 
Example:
```sh
$ helm repo add bitnami-sealed-secrets https://bitnami-labs.github.io/sealed-secrets
```

Show the chart values for the version you're upgrading to. 
Example:
```sh
$ helm show values bitnami-sealed-secrets/sealed-secrets --version 2.1.8
```

Update the Flux HelmRelease values that need to be overridden according to the chart values.

## Tasks

### Sealing a secret
See the "Useful Commands" section above.

### Re-sealing a secret
SWE will occasionally ask us to seal/re-seal secrets for their deployments/helm releases, since they don't have access to view secrets.

You can view existing secrets using an IDE such as [Lens](https://k8slens.dev/), and connect to the desired cluster. There will be buttons to display secrets.

The other way is to use the command line. Assuming you have `jq`  and `yq` installed, and continuing from a previous example:

```sh
$ kubectl get secret -n harbor harbor-test-values -o json | jq '.data | map_values(@base64d)' | yq eval '."values.yaml"' -
```

## Troubleshooting
**TODO:** List common errors and how to troubleshoot them.

## Disaster Recovery
The sealed secrets key is kept in Keybase k8s-bootstrap repo, `keybase://team/sweinfra.sudo/k8s-bootstrap` in their respective folder.  

HOWEVER: These are migrating to CyberArk's Manage Items.  [Here is a KB article about this functionality](https://pennstate.service-now.com/sp?id=kb_article_view&sysparm_article=KB0020586)

### Backing up a sealed secret key
If you do want to make a backup of the encryption private keys, it's easy to do from an account with suitable access.  

NOTE: This file will contain the controller's public + private keys and should be kept omg-safe!

1) Navigate to the directory you want to backup your keys to.

1) `kubectx` to the approprate cluster

1) Run the following commands to obtain the key in yaml form to a file.
```sh
kubectl get secret -n kube-system -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml > sealed-secrets-key.yaml
echo "---" >> sealed-secrets-key.yaml
kubectl get secret -n kube-system sealed-secrets-key -o yaml >> sealed-secrets-key.yaml
```
NOTE: you need the second statement only if you ever installed sealed-secrets older than version 0.9.x on your cluster.

### Restoring a sealed secret key
To restore from a backup after some disaster, just put that secrets back before starting the controller - or if the controller was already started, replace the newly-created secrets and restart the controller:

```sh
kubectl apply -f sealed-secrets-key.yaml
kubectl delete pod -n kube-system -l name=sealed-secrets-controller
```

Source: https://github.com/bitnami-labs/sealed-secrets#how-can-i-do-a-backup-of-my-sealedsecrets

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.
