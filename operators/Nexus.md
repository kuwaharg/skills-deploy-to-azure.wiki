# Nexus Repository Manager

- [Nexus Repository Manager](#nexus-repository-manager)
- [About](#about)
  - [Documentation](#documentation)
- [Our Environment](#our-environment)
  - [Deployment](#deployment)
    - [Web Application](#web-application)
    - [Remote Access](#remote-access)
    - [Installation location](#installation-location)
    - [Snapshots](#snapshots)
  - [Access](#access)
    - [Server](#server)
    - [Web App](#web-app)
    - [Integrations](#integrations)
  - [Components](#components)
  - [Dependencies](#dependencies)
  - [Repositories](#repositories)
- [Communication](#communication)
- [Monitoring, Notifications, Logs](#monitoring-notifications-logs)
  - [Monitoring](#monitoring)
  - [Notifications](#notifications)
  - [Logging](#logging)
- [Useful Commands](#useful-commands)
- [Maintenance](#maintenance)
  - [Duties](#duties)
  - [Upgrades](#upgrades)
    - [How to upgrade the Nexus Web Application](#how-to-upgrade-the-nexus-web-application)
      - [Upgrade Overview](#upgrade-overview)
      - [Perform prep work](#perform-prep-work)
      - [Perform the upgrade](#perform-the-upgrade)
  - [Tasks](#tasks)
    - [How to renew the SSL Certificate](#how-to-renew-the-ssl-certificate)
      - [Obtain Certificates](#obtain-certificates)
      - [Prepare the Certificates](#prepare-the-certificates)
      - [Verification](#verification)
      - [Implement Certificate](#implement-certificate)
  - [Troubleshooting](#troubleshooting)
  - [Test Plan](#test-plan)
- [TODO](#todo)


# About
Sonatype Nexus is an artifact repository used for storing several different kinds of artifacts (in our environment, primarily maven and NPM assets).  It currently resides in a single VM.  While [Harbor](Harbor.md) is the image registry for Docker images and Helm charts, a backup copy can be found here.

It is critical to the application development process because it allows application artifacts to be built and run in containers, but does not affect anything already running in production since the container image has a copy of the artifact already.

For example: if Nexus is unavailable, production workloads will continue to run.

However, if a hotfix or patch needs to be deployed to production, developers will be unable to do so without Nexus being available.

## Documentation
Documentation for Sonatype Nexus can be found on their website: https://support.sonatype.com/hc/en-us/articles/115000350007?_ga=2.11775410.708795761.1547559823-293261369.1527855991

### Duo/MFA Documentation
Duo was removed from 2023, which Nexus was previously using (via a LDAP Duo proxy). 
See the [Word doc](https://pennstateoffice365.sharepoint.com/:w:/r/sites/EITInfrastructureWebAppsTeam/_layouts/15/Doc.aspx?sourcedoc=%7B42C5BB3A-68B9-4987-93A0-DF975F821421%7D&file=Duo%20to%20MFA%20Migration%20-%20Nexus.docx&action=default&mobileredirect=true) for more details (this eventually needs to be put into Git).


# Our Environment

## Deployment
Currently Nexus is housed on its own VM in VM Hosting.  The VM can be accessed in [Vcenter](https://vcenter.blue.psu.edu) or through [Morpheus](https://my.hosting.psu.edu). A Web UI is available to explore the assets, ssh is used to remotly access the server. 

Snapshots can be taken in Morpheus. 

> NOTE: Although the server has a public IP address, but it is presumably locked down from being publicly available over the internet via firewall rules

### Web Application
You can access the website at: [https://nexus.util.k8s.psu.edu/](https://nexus.util.k8s.psu.edu/).

However, programmatica access to Nexus (e.g. token-based for CI/apps) should continue to use [https://nexus.ci.psu.edu/](https://nexus.ci.psu.edu/)

It uses LDAP (dirapps) for authentication
### Remote Access
While on VPN, you can SSH into the server like so:
```sh
ssh nexus-p03.ci.psu.edu
```

### Installation location


You can find the installation in the `/opt/nexus` directory, which is a symlink to the currently used version.

For example, in the `/opt` directory, you'll see something like the following:
```
drwxr-xr-x  10 nexus  nexus        181 Sep  3  2021 nexus-3.34.0-01
drwxr-xr-x   4 nexus  nexus         60 Feb  1  2022 sonatype-work
drwxr-xr-x  10 nexus  nexus        181 May  1 14:39 nexus-3.52.0-01
lrwxrwxrwx   1 root   root          15 May  2 06:13 nexus -> nexus-3.52.0-01
```

The `/opt/sonatype-work` directory is a separate 1 TB disk mounted under `/opt`. It holds most of the actual Nexus configuration as well as the artifacts (blobs).

```
# df -h
Filesystem                       Size  Used Avail Use% Mounted on
devtmpfs                         7.8G     0  7.8G   0% /dev
tmpfs                            7.8G     0  7.8G   0% /dev/shm
tmpfs                            7.8G  555M  7.3G   7% /run
tmpfs                            7.8G     0  7.8G   0% /sys/fs/cgroup
/dev/mapper/BootDiskVG-RootLV     21G  7.2G   14G  35% /
/dev/sdb                          50G   33M   50G   1% /opt/repository
/dev/mapper/repository-data      1.3T  1.1T  206G  84% /opt/sonatype-work
/dev/mapper/BootDiskVG-VarLogLV  4.0G  105M  3.9G   3% /var/log
/dev/sda1                        509M  211M  299M  42% /boot
```

### Snapshots
when you take a snapshot delta files are created for each attached drive, and that's where data changes will be recorded until you remove the snapshot at which point it will merge the changes in. It's really more about the amount of data changes as a concern more so than the attached storage size, as the snapshot delta files can grow rather large and have extra I/O calls.

See the [VM Hosting Snapshot KB](https://pennstate.service-now.com/sp?id=kb_article_view&sysparm_article=KB0015208)

## Access
### Server
Members of the UMG `umg/up.infra-ai-app-platforms-k8s` have access to the linux server via a bastion host.

### Web App
Members of the UMG `umg/psu.eit.harbor.admins` group can access the Web Application

### Integrations
Nexus is primarily used by Software Engineering for the following artifact types:
- Maven (Java)
- NPM (JavaScript, NodeJS, etc.)
- NuGet (.NET)

Application SBOMs will typically specify external libraries and dependencies, some of which will proxy via Nexus and some that are hosted locally (e.g. custom-developed). See https://help.sonatype.com/repomanager3/nexus-repository-administration/repository-management for more information

In our environment, Nexus is usually used in the following ways:
- From CI/CD pipelines (using the `aitci` GitLab bot/service account)
- During the software development process from developer workstations (using `mvn` via `pom.xml` files for example)

## Components
**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

## Dependencies
**TODO:** What services are dependent on this operator/services or what does this service depend on.

## Repositories
N/A

# Communication
**TODO:** Who do we notify when we have questions, want to make changes, or just inform people about the service. 

# Monitoring, Notifications, Logs
## Monitoring
Nagios monitors the host and certificates, but currently doesn't check if the application is up or not.

## Notifications
Nagios notifications are sent though regular channels.

## Logging
Logs related to Nexus can be found in `/opt/sonatype-work/nexus3/log`

List of important log files:

- `nexus.log` - This is the main application log (good for troubleshooting errors and issues).
- `request.log` - This contains the HTTP request logs

Older logs are archived and compressed daily, and kept for around a month.

# Useful Commands
**TODO:** Any commands that are useful for the service

# Maintenance
## Duties
Regular linux maintenance should be performed periodicly (kernal upgrades, etc)

## Upgrades
### How to upgrade the Nexus Web Application
Nexus should be updated periodically to address security issues and new features.  Be sure to review the release notes and discuss upgrades with stakeholders.

Current release notes can be found at https://help.sonatype.com/repomanager3/product-information/release-notes/2023-release-notes/sonatype-nexus-repository-3.52.0-release-notes

#### Upgrade Overview
General process for performing upgrades:
1. Submit a change request (see CHG0105437 for an example change request to upgrade Nexus). It's recommended to have members from SWE available to help with testing after the upgrade has been completed
2. Perform prep work prior to the upgrade (see below)
3. Perform the actual upgrade (see below)
4. Testing (see the "Testing" section below)

Ideal time to upgrade Nexus is during the maintenance window, such as 6 AM. The upgrade itself should take less than 5 minutes, in which you'll know very quickly whether the upgrade was successful or not.

The testing process will take longer.

Follow the upgrade instructions at for more information: https://support.sonatype.com/hc/en-us/articles/115000350007?_ga=2.11775410.708795761.1547559823-293261369.1527855991

#### Perform prep work
To prep for the upgrade, we can do the following on the server:
- Download the archive (go to https://help.sonatype.com/repomanager3/product-information/download)
- Extract the archive into the `/opt` directory

SSH to the server and perform the following (substituting the version numbers as needed):
```sh
# assuming 3.52 is the version we want to upgrade to, and it currently does not exist on the server
$ cd /opt
$ wget https://download.sonatype.com/nexus/3/nexus-3.52.0-01-unix.tar.gz
$ tar -xvf nexus-3.52.0-01-unix.tar.gz
# there should be a nexus-3.52.0-01 directory now
$ chown nexus:nexus -R nexus nexus-3.52.0-01
$ rm -f nexus-3.52.0-01-unix.tar.gz
```

We use the default configuration options of the Nexus runtime, so this step isn't neccessary but if you wanted to, you can diff the changes:
```sh
$ cd /opt/nexus
# get all differences in the Nexus etc direcotry
$ diff -R etc/ ../nexus-3.52.0-01/etc/
```

#### Perform the upgrade
On the day/time of the upgrade, first you'll want to take a VM snapshot (this takes about a minute). Note that at the time of this writing, a VM can only have one snapshot at a time.

Once the snapshot has been completed, SSH to the server and perform the following (substituting the version numbers as needed):
```sh
$ systemctl stop nexus
$ cd /opt
$ rm -f nexus
$ ln -s nexus-3.52.0-01 nexus
$ systemctl start nexus
```

Wait a few seconds, then check to make sure the serviec is up and running:
```sh
$  systemctl status nexus
```

Look at `nexus.log`, which should show output that looks like this:
> 2023-05-02 06:15:26,283-0400 INFO  [FelixStartLevel]  *SYSTEM org.sonatype.nexus.extender.NexusLifecycleManager - Start UPGRADE
> 2023-05-02 06:15:26,445-0400 INFO  [FelixStartLevel]  *SYSTEM org.sonatype.nexus.upgrade.internal.orient.UpgradeServiceImpl -
> - - - - - - - - - - - - - - - - - - - - - - - - -
> Begin upgrade
> - - - - - - - - - - - - - - - - - - - - - - - - -
> 2023-05-02 06:15:26,446-0400 INFO  [FelixStartLevel]  *SYSTEM org.sonatype.nexus.upgrade.internal.orient.UpgradeServiceImpl - Checkpoint component
> 2023-05-02 06:16:04,353-0400 INFO  [FelixStartLevel]  *SYSTEM org.sonatype.nexus.upgrade.internal.orient.UpgradeServiceImpl - Checkpoint config
> 2023-05-02 06:16:04,559-0400 INFO  [FelixStartLevel]  *SYSTEM org.sonatype.nexus.upgrade.internal.orient.UpgradeServiceImpl - Checkpoint elasticsearch
> 2023-05-02 06:16:04,559-0400 INFO  [FelixStartLevel]  *SYSTEM org.sonatype.nexus.upgrade.internal.orient.UpgradeServiceImpl -
> - - - - - - - - - - - - - - - - - - - - - - - - -
> Apply upgrade
> - - - - - - - - - - - - - - - - - - - - - - - - -
> 2023-05-02 06:16:04,560-0400 INFO  [FelixStartLevel]  *SYSTEM org.sonatype.nexus.upgrade.internal.orient.UpgradeServiceImpl - Upgrade component from 1.15 to 1.16
> 2023-05-02 06:16:04,676-0400 INFO  [FelixStartLevel]  *SYSTEM com.orientechnologies.orient.core.index.OIndexRebuildOutputListener - $ANSI{green {db=component}} - Rebuilding index component.asset_bucket_rid_idx (estimated 677,239 items)...

This indicates that Nexus is starting to upgrade it's internal database and components.

In a minute or so, you should see this:
> - - - - - - - - - - - - - - - - - - - - - - - - -
> Upgrade complete
> - - - - - - - - - - - - - - - - - - - - - - - - -

In another minute, you should see this:
> -------------------------------------------------
> Started Sonatype Nexus OSS 3.52.0-01
> -------------------------------------------------

At this point, the website should be available for you to login to, and tests can now begin.

## Tasks
### How to renew the SSL Certificate

#### Two certs associated with Nexus

There are 2 certs used with Nexus, with different update paths:

* https://nexus.util.k8s.psu.edu/ = This cert is part of the *.util.k8s.psu.edu wildcard cert that is installed manually by k8s admins into the util cluster (for the end user auth proxy).
    * see https://git.psu.edu/webapp-infra/services/kubernetes/prod-services/-/blob/master/kubernetes/on-prem/ssl-certificates.md
* https://nexus.ci.psu.edu/ = See below.  This cert is updated automatically on the RHEL9 box via certbot.

#### Obtain Certificates - Automatically with Certbot

This procedure is now in use (starting on Nov 7, 2024).

It now all starts here with the [certbot](Nexus/etc_cron.d_certbot) cron file:

```
[root@nexus-p03 ~]# cat /etc/cron.d/certbot
10 3 * * 2 root certbot renew --server https://acme.sectigo.com/v2/InCommonRSAOV --config-dir /etc/acme --logs-dir /var/log/acme --work-dir /var/lib/acme | /usr/bin/mailx -s "nexus.ci.psu.edu certbot status" umg-up.infra-ai-app-platforms-k8s.certs@psu.edu
```

So Tuesday mornings in the wee hours, certbot will check to see if there's a pending update to the current cert.  It will do nothing more than send the team email that it checked and found nothing to do most weeks of the year.

Once the cert is within 30 days of renewal (again, this only runs on Tuesdays, so will be up to a week shy of 30 days out), certbot will pull in fresh certs from Sectigo (COMODO)'s Cert-Manager ACME interface for InCommon customers.

The new files will be placed under /etc/acme/archive/nexus.ci.psu.edu/, with a freshened incremental nonce in the name, and then symlinked from /etc/acme/live/nexus.ci.psu.edu/.

Then certbot will call the deploy scripts it finds under /etc/acme/renewal-hooks/deploy/, including the [package-cert-and-restart-nexus.sh](Nexus/package-cert-and-restart-nexus.sh) script that will package up the cert, key, and full trust chain (including the root) into a PKCS12 file, and then repackage it as a JKS file, and then drop it into place then restart the nexus application.

Detail as to how we used to do it is in the next section.

TODO:
* Get email delivery to work. = tested with jcd; to be tested from Cron on Tue, Nov 12, 2024.
* Figure out why the RSA ACME endpoint is now forcing us to use ECC certs.
* Remove AAA root cert from workflow before it expires in 4 years (or we stop using this product and don't care).

For details on how certbot was installed and configured, see [auxiliary-services/Nexus/certbot_setup.md](Nexus/certbot_setup.md).

#### Obtain Certificates - the old Manual Method

You can either renew the existing certificate in cert-manager.com or obtain a new one with a new key.  These directions assume you are going to renew the exiting certificate and use the existing certificate key.

#### Prepare the Certificates

Items needed:
- Keystore Password - found in `/opt/sonatype-work/nexus3/etc/jetty-https.xml` as KeyStorePassword value
- Private key (nexus.ci.psu.edu.key) - in Keybase
- Intermediate certs (nexus_ci_psu_edu_interm.cer) - Downloaded from InCommon
- Certificate (nexus_ci_psu_edu_cert.cer) - Downloaded from InCommon

1. Create a certificate chain with openssl:
```sh
openssl pkcs12 -export -in nexus_ci_psu_edu_cert.cer -inkey nexus.ci.psu.edu.key -out nexuscert.p12 -name nexus.ci.psu.edu -CAfile nexus_ci_psu_edu_interm.cer -caname root -chain
```

1. Convert it into a JKS keystore (A format Nexus can read it.)
```sh
keytool -importkeystore -srckeystore nexuscert.p12 -destkeystore nexus.ci.psu.edu.jks -deststoretype jks
```

#### Verification

1. Verify keystore has 4 certificates and is valid for the correct dates:
```sh
keytool -v -list -keystore nexus.ci.psu.edu.jks
```

Here is an example of the verification output.  Note the `Valid from` dates, and it has 4 certificates (certs and interm)
```sh
Alias name: nexus.ci.psu.edu
Creation date: Dec 6, 2022
Entry type: PrivateKeyEntry
Certificate chain length: 4
Certificate[1]:
Owner: CN=nexus.ci.psu.edu, O=The Pennsylvania State University, ST=Pennsylvania, C=US
Issuer: CN=InCommon RSA Server CA, OU=InCommon, O=Internet2, L=Ann Arbor, ST=MI, C=US
Serial number: 148d2e788457756747b27e0664cf28b1
Valid from: Mon Dec 05 19:00:00 EST 2022 until: Wed Dec 06 18:59:59 EST 2023
…
Certificate[2]:
…
Certificate[3]:
…
Certificate[4]:
```

NOTE: You may see this warning.  You can ignore it as nexus uses the propritary format. Converiting it will not work.
```sh
Warning:
<nexus.ci.psu.edu> uses the SHA1withRSA signature algorithm which is considered a security risk. This algorithm will be disabled in a future update.
The JKS keystore uses a proprietary format. It is recommended to migrate to PKCS12 which is an industry standard format using
```

#### Implement Certificate
**Note: You must be root or use sudo to do this portion of the process**

1. Stage the certificate in the nexus keystore directory, by copying the jks file to the directory and then going to it:
```sh
cp nexus.ci.psu.edu.jks /opt/sonatype-work/nexus3/etc/keystore/keystore.new
cd /opt/sonatype-work/nexus3/etc/keystore/
```

1. Update the permissions and user for the new keystore file
```sh
chmod 640 keystore.new
chown nexus:nexus keystore.new
```

1. Move the current certificate to a backup file name, and then move the new one in its place:
```sh
mv keystore.jks keystore-`date +%Y%m%d`.old
mv keystore.new keystore.jks
```

1. Restart the nexus service:
```sh
service nexus restart
```

1. Wait a few minutes for the service to restart.  You can review the logs for any issues.

1. Once restarted, verify in your web browers that the certificate has been updated.

## Troubleshooting
**TODO:** List common errors and how to troubleshoot them.

## Test Plan
See the Integrations section above for a reminder of how Nexus is used.

1. Go to the website [https://nexus.ci.psu.edu/#browse/welcome](https://nexus.ci.psu.edu/#browse/welcome) and see if you can log in
   - Test search
2. Each repository type should ideally be tested for both pushing and pulling artifacts (from both hosted and proxy repositories):
   - Maven: example is https://git.psu.edu/ais-swe/starfish-access/-/jobs/936782
     - So to rerun to test access to Nexus, go to https://git.psu.edu/ais-swe/starfish-access/-/jobs, and
       - find a "Compile" job and re-run it if not fresh (note that this also pulls images from Nexus)
       - find a "Kaniko:Build" job and re-run it if not fresh
       - find a "Nexus:push:release" job and re-run it; this pushes completed objects into Nexus
   - NPM: example is https://git.psu.edu/ais-swe/ux/components/-/jobs/936797
     - `npm audit`
     - `npm install`
   - NuGet

# TODO
Future Plans:

- Move charts, Docker Images, and some other assets to Harbor
  - There are still Dockerfiles still referencing Nexus
  - Due to that reason, pipelines are still pushing to Nexus in addition to Harbor
- Move Nexus to the util cluster (containerized)
