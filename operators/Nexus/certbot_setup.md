# Setup the certbot rotation of the nexus.ci.psu.edu cert

## Install the certbot rpm package

```
[jcd@nexus-p03 ~]$ sudo yum install certbot
...
Installed:
  certbot-2.11.0-1.el9.noarch          fontawesome-fonts-1:4.7.0-13.el9.noarch  python-josepy-doc-1.13.0-1.el9.noarch  python3-acme-2.11.0-1.el9.noarch          python3-certbot-2.11.0-1.el9.noarch
  python3-cffi-1.14.5-5.el9.x86_64     python3-configargparse-1.7-1.el9.noarch  python3-configobj-5.0.6-25.el9.noarch  python3-cryptography-36.0.1-4.el9.x86_64  python3-importlib-metadata-4.12.0-2.el9.noarch
  python3-josepy-1.13.0-1.el9.noarch   python3-parsedatetime-2.6-5.el9.noarch   python3-ply-3.11-14.el9.noarch         python3-pyOpenSSL-21.0.0-1.el9.noarch     python3-pycparser-2.20-6.el9.noarch
  python3-pyrfc3339-1.1-11.el9.noarch  python3-pytz-2021.1-5.el9.noarch         python3-zipp-3.20.1-2.el9.noarch
```

## Configure an ACME account for certbot to use

1. You will need to use established privileges (or get them) to the "DRAO Admin - SSL" role over the "App Infra" department of "The Pennsylvania State University" organization.

    * Submit a ticket to the "Secure Certificates" service via their [Service Now Request Form](https://pennstate.service-now.com/sp?id=sc_cat_item&sys_id=1da27b79dbe3dc90587ea015ca961951) if you need to request a new subscription or change privileges.
    * Justin did this at one point for everyone who reports to him.

1. Log into the Sectigo (f.k.a. COMODO) Cert-Manager at https://cert-manager.com/customer/InCommon/ using the "InCommon Federated Login" link.

1. If we didn't have it already, request authorization for the "App Infra" department to request certs for the "nexus.ci.psu.edu" name via the "Domains" navigation menu in Cert-Manager.
    * You may ask for privileges to the "nexus.ci.psu.edu" name explicitly and/or you may ask for privileges to names under the ci.psu.edu domain in general via the `*.ci.psu.edu` authorization wildcard (not to be confused with the `*.ci.psu.edu` certificate name wildcard, which we are not using).  It seems we have both of these authorizations and had them before we automated renewals via certbot.  You need them also for manual renewals.

1. Create an ACME account (if needed), or select an existing one to obtain current credentials and configure domain authorization.
    * Go to the "Enrollment" > "ACME" menu in Cert-Manager.
    * Select the "https://acme.sectigo.com/v2/InCommonRSAOV" endpoint in order to request typical RSA-key based certificates (what we are using now).
        * NOTE: For some reason, Jeff is getting ECC-key certs via this method and he has yet to troubleshoot why.
        * You can alternatively use the "https://acme.sectigo.com/v2/InCommonECCOV" endpoint to explicitly request ECC certs.
        * Eventually, Jeff wants to try out the "Universal ACME" endpoint to see what alternative options he gets to use with it, such as to get 398-day lifetime certs, or maybe workaround the ECC-instead-of-RSA certs problem.
        * And, yes, you may also use the REST endpoint(s) for getting certificates, but that would require you write your own client instead of use certbot.
    * Press the "Accounts" button that appears above your endpoint selection.
    * Select an existing account, or press the green-circled "+" button to create a new one.
    * While creating a new one, or click "Edit" of an existing, specify the "nexus.ci.psu.edu" name here in the "Domains" list in order to authorize this ACME account to request certs by that name.
        * The "sectigo-k8s" account was originally tested for this purpose, but Jeff decided to make the new one, "sectigo-k8s-nexus" for certbot-on-rhel so the other can remain a property of the k8s stack.
        * It should be possible to use the "*.ci.psu.edu" wildcard domain authorization here.
        * For some reason the "Status" may linger on "pending" for an extended period of time, but doesn't appear to block progress.
        * Ron Rossman told Jeff that the "Universal ACME" interface doesn't have a domain restriction, so accounts created there should be able to request certs for any domain authorized to your "App Infra" department.
    * After creating a new account, or by backing out of the "Edit" menu and then choosing "Details" on an existing account, you shoulud be able to see the "Account ID" aka "Key ID" and "HMAC Key" values.
        * As the following blue example section demonstrates, you should use the value in "Key ID" for the certbot `--eab-kid` switch and "HMAC Key" for `--eab-hmac-key`.

## Prototype the initial cert request

The first time you use certbot, you may need to use a verb like `certonly` in order to setup the /etc/acme config folder (the name we prefer to use for --config-dir vs the certbot default of /etc/letsencrypt).  This also configures the /etc/acme/accounts/acme.sectigo.com/v2/InCommonRSAOV/ subfolder (e.g. e1fb6d48c9efbb245e37a58819fd0977) with files like private_key.json, meta.json, regr.json based on the values you used for --eab-kid --eab-hmac-key that first time.  Subsequent calls to `certbot` seem to ignore those --eab-kid --eab-hmac-key switches and instead prefer to use what's in that config folder for authenticating to ACME.

`certonly` is the verb you want to use for a "new" (to certbot) certificate and you want to use the ACME account vs registering via a web server challenge.  We will use the `renew` verb when renewing.

```
[jcd@nexus-p03 ~]$ date ; sudo -u nexus /usr/bin/certbot certonly --standalone --server https://acme.sectigo.com/v2/InCommonRSAOV --noninteractive --verbose --agree-tos --email umg-up.infra-ai-app-platforms-k8s@psu.edu --eab-kid Pu..................-A --eab-hmac-key 4g......................[redacted]..................................................6w --config-dir /etc/acme --logs-dir /var/log/acme --work-dir /var/lib/acme --domain nexus.ci.psu.edu --cert-name nexus.ci.psu.edu -v ; date
```

This will create files like:

* /etc/acme/renewal/nexus.ci.psu.edu.conf = configuration for how to renew the nexus.ci.psu.edu cert.  You can uncomment `renew_before_expiry = 30 days` and modify in order to choose a different renewal threshold here.
* /etc/acme/live/nexus.ci.psu.edu/ = folder with a README and 4 symlinks that are updated to point to the latest version of each file
    * cert.pem (just the leaf cert)
    * privkey.pem (private key, which is regenerated each year)
    * chain.pem (the two intermediates certs, InCommon and USERTrust)
        * There is also a root version of the USERTrust cert (expires in 2038) that is poised to take over from the "AAA Certificate Services" root that is due to expire in 2028.
        * Certbot seems to want to pull the signed-by-AAA intermediate version of USERTrust.
    * fullchain.pem (this is the leaf cert + the 2 intermediates, but doesn't include a root)
* /etc/acme/archive/nexus.ci.psu.edu/ = This folder contains the actual data files for the live folder's symlinks; the real data files contain a nonce in the name, e.g. cert1.pem, cert2.pem, that is incremented each time a new cert is obtained.

### Verify renewal works

Jeff went an extra step after the above prototype and replaced the four files in /etc/acme/archive/nexus.ci.psu.edu/ with equivalent files he pulled out of the most recent JKS file.  Then he ran `certbot renew` to verify it was time for certbot to get the new files and verify that the renew action works.  This should reduce chances of a problem next year.

For this he did:

1. Convert the JKS file back to PKCS12 format:

```
[jcd@nexus-p03 ~]$ date ; sudo keytool -importkeystore -srckeystore /opt/sonatype-work/nexus3/etc/keystore/keystore.jks -destkeystore nexus.ci.psu.edu.2023.pkcs12 -deststoretype pkcs12 ; date
Wed Nov  6 11:06:18 PM EST 2024
Importing keystore /opt/sonatype-work/nexus3/etc/keystore/keystore.jks to nexus.ci.psu.edu.2023.pkcs12...
Enter destination keystore password:
Re-enter new password:
Enter source keystore password:
Entry for alias nexus.ci.psu.edu successfully imported.
Import command completed:  1 entries successfully imported, 0 entries failed or cancelled
Wed Nov  6 11:06:36 PM EST 2024
```

1. Obtain the key from `openssl pkcs12` output:

```
[jcd@nexus-p03 ~]$ openssl pkcs12 -in nexus.ci.psu.edu.2023.pkcs12 -nodes
...
... look for ...
-----BEGIN PRIVATE KEY-----
...
-----END PRIVATE KEY-----
... and copy that out ...
```

```
[jcd@nexus-p03 ~]$ cat > nexus.ci.psu.edu.2023.key
-----BEGIN PRIVATE KEY-----
...
-----END PRIVATE KEY-----
^D
```

1. Obtain the certs from `openssl s_client`

Ideally, we should be able to get all of the certs from `openssl pkcs12` or `openssl x509`, but Jeff didn't figure it out as fast as he could just run `openssl s_client`.

```
[jcd@nexus-p03 ~]$ openssl s_client -showcerts -connect nexus.ci.psu.edu:443 > nexus.ci.psu.edu.2023.certs
[jcd@nexus-p03 ~]$ grep -n -e BEGIN -e END nexus.ci.psu.edu.2023.certs
8:-----BEGIN CERTIFICATE-----
46:-----END CERTIFICATE-----
51:-----BEGIN CERTIFICATE-----
86:-----END CERTIFICATE-----
91:-----BEGIN CERTIFICATE-----
122:-----END CERTIFICATE-----
127:-----BEGIN CERTIFICATE-----
151:-----END CERTIFICATE-----
[jcd@nexus-p03 ~]$ bc -l
bc 1.07.1
Copyright 1991-1994, 1997, 1998, 2000, 2004, 2006, 2008, 2012-2017 Free Software Foundation, Inc.
This is free software with ABSOLUTELY NO WARRANTY.
For details type `warranty'.
46-8+1
39
86-51+1
36
122-91+1
32
151-127+1
25
[jcd@nexus-p03 ~]$ tail -n +8 nexus.ci.psu.edu.2023.certs | head -n 39 > nexus.ci.psu.edu.2023.nexus_cert
[jcd@nexus-p03 ~]$ tail -n +51 nexus.ci.psu.edu.2023.certs | head -n 36 > nexus.ci.psu.edu.2023.incommon_int
[jcd@nexus-p03 ~]$ tail -n +91 nexus.ci.psu.edu.2023.certs | head -n 32 > nexus.ci.psu.edu.2023.usertrust_int
[jcd@nexus-p03 ~]$ tail -n +127 nexus.ci.psu.edu.2023.certs | head -n 25 > nexus.ci.psu.edu.2023.aaa_root
```

1. Construct a simulated /etc/acme/archive/nexus.ci.psu.edu folder

```
[root@nexus-p03 ~]$ sudo mv /etc/acme/archive/nexus.ci.psu.edu /etc/acme/archive/nexus.ci.psu.edu.ECC_2024
[root@nexus-p03 ~]$ sudo mkdir /etc/acme/archive/nexus.ci.psu.edu
[root@nexus-p03 ~]$ sudo cp nexus.ci.psu.edu.2023.nexus_cert /etc/acme/archive/nexus.ci.psu.edu/cert1.pem
[root@nexus-p03 ~]$ sudo cp nexus.ci.psu.edu.2023.key /etc/acme/archive/nexus.ci.psu.edu/privkey1.pem
[root@nexus-p03 ~]$ sudo sh -c 'cat nexus.ci.psu.edu.2023.incommon_int nexus.ci.psu.edu.2023.usertrust_int > /etc/acme/archive/nexus.ci.psu.edu/chain1.pem'
[root@nexus-p03 ~]$ sudo sh -c 'cat nexus.ci.psu.edu.2023.nexus_cert nexus.ci.psu.edu.2023.incommon_int nexus.ci.psu.edu.2023.usertrust_int > /etc/acme/archive/nexus.ci.psu.edu/fullchain1.pem'
```

1. Run the cron

```
[root@nexus-p03 archive]# cat /etc/cron.d/certbot
10 3 * * 2 root certbot renew --server https://acme.sectigo.com/v2/InCommonRSAOV --config-dir /etc/acme --logs-dir /var/log/acme --work-dir /var/lib/acme | /usr/bin/mailx -s "nexus.ci.psu.edu certbot status" umg-up.infra-ai-app-platforms-k8s.certs@psu.edu
```

```
[root@nexus-p03 archive]# date ; certbot renew --server https://acme.sectigo.com/v2/InCommonRSAOV --config-dir /etc/acme --logs-dir /var/log/acme --work-dir /var/lib/acme | /usr/bin/mailx -s "nexus.ci.psu.edu certbot status" umg-up.infra-ai-app-platforms-k8s.certs@psu.edu ; date
Thu Nov  7 01:10:09 AM EST 2024
Saving debug log to /var/log/acme/letsencrypt.log
Renewal configuration file /etc/acme/renewal/nexus.ci.psu.edu.conf is broken.
The error was: target /etc/acme/archive/nexus.ci.psu.edu/cert2.pem of symlink /etc/acme/live/nexus.ci.psu.edu/cert.pem does not exist
Skipping.
0 renew failure(s), 1 parse failure(s)
Ask for help or search for solutions at https://community.letsencrypt.org. See the logfile /var/log/acme/letsencrypt.log or re-run Certbot with -v for more details.
s-nail: Cannot start /usr/sbin/sendmail: executable not found (adjust *mta* variable)
/root/dead.letter 18/718
s-nail: ... message not sent
Thu Nov  7 01:10:09 AM EST 2024
```

This worked (cert acquired, packed into PKCS12, then JKS, nexus restarted, cert works), except for the bit to send email.

Jeff fxed this (see below).  We'll expect to see a no-op email this coming Tueday.

## Install / configure mail delivery

```
[root@nexus-p03 archive]# yum install s-nail
...

[root@nexus-p03 ~]# yum install postfix
...
```

Add nexus.ci.psu.edu to the postfix role in cfengine, so to configure it to send mail via the smtp gateway (otherwise, it would be blocked per Penn State outgoing email firewall rules).

https://git.psu.edu/eit/cfengine/-/merge_requests/1588

Arguably, this should have been done first as it would install at least the postfix package automatically.

Verify mailx can send email to jcd@psu.edu.  Wait until Tuesday to verify the rest.

Oh, yeah, Jeff also created the umg-up.infra-ai-app-platforms-k8s.certs@psu.edu UMG, roughly based on umg-up.infra-ai-app-platforms-k8s@psu.edu (just append ".certs" to the name), but dropped Sean, to share email with the team.
