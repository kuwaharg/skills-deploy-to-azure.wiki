# OpenLDAP backup and restore for k8s

The OpenLDAP software contains [admin documentation](https://www.openldap.org/doc/) including how to use commands such as `slapcat` or `ldapsearch` to backup a database and `slapadd` or `ldapadd`/`ldapmodify` to restore a database.

This will guide basic practices specific and useful to our k8s environment.

## Basic concepts

The slap* commands (slapadd, slapcat, slapd) all speak directly to the files on the filesystem, so need local filesystem access, use filesystem permission controls (and not LDAP ones) to grant/deny access, and need to be used with care when multiple programs are accessing the database files simultaneously.

The ldap* commands (ldapadd, ldapmodify, ldapsearch) all speak to a running LDAP service (slapd process) using the LDAP protocol. They let the slapd server process provide synchronization, serialization, locking and permission controls when multiple readers and writers are contending for the same data in the database.

ldap* commands may connect over a UNIX domain socket on the same container using the ldapi:/// scheme, or via a TCP connection to port 389 (unencrypted, or StartTLS encrypted) via the ldap:// scheme or port 636 (TLS encrypted at start) via the ldaps:// scheme.

When using the ldapi:/// scheme, one can use local filesystem (e.g. root) privileges to bypass normal LDAP authentication/authorization rules via the `-Y EXTERNAL` authentication switch to the ldap* commands.

The data DITs by default use the Lightening Memory Mapped Database (LMDB) engine for storing data into files on disk.  These are sparse files that are memory mapped (using the mmap() system call) to keep as much of the database files in RAM for maximal read efficiency (it can take less than a second to read an entire server's database).  You will usually see a file called data.mdb for the data and one called lock.mdb for the lock table.

### Data Sensitivity

* The cn=config DIT contains cleartext admin credentials needed for syncrepl (credentials field of oldSyncrepl attributue on the olcDatabase=* entries that have replication enabled).
* The data DIT may contain base64 encoded, hashed admin credentials for some special principals, such as the fortress admin credential used by the fortress-service app.  E.g. cn=fortress-service,ou=DSA,dc=ft-dev,dc=ais,dc=psu,dc=edu is the one for dev.

## Procedures

### Backup

LDAP databases may be backed up via:

* `slapcat` command; read the database files to convert the database into the LDIF format (human readable/writable text).
* `ldapsearch` command; same output format as slapcat, but pull from the running LDAP server.  You may need to ensure permissions (run with the right -D and -w/-W/-y switches) and search parameters are correct to receive all entries in the database, and all elements (including operational attributes e.g. "* +").
* File copies.  The LMDB database (*.mdb files) uses a technique that aims to keep database integrity at all times that individual file data blocks written to disk either succeed or fail as a unit.  So it is generally safe to copy a file from a running server.  Incomplete transactions in progress will not have the final data block written and will be discarded when the next slapd process runs against those database files.
* Velero backup.  This should include database file copies from the persistent volumes.

#### slapcat

When identifying which DIT to backup, be it cn=config (ldif files stored in the config PV) or the data tree, e.g. for prod dc=ft-prod,dc=ais,dc=psu,dc=edu, you may use the -b switch to identify it by baseDN

OR you may just choose it by number with the -n switch, 0 for config and 1 for data.

Examples:

```
kubectl exec -it ftdev-0 -- /usr/local/openldap/sbin/slapcat -n 0 > ftdev-0.slapcat-n0.config.20240426.1300.ldif
kubectl exec -it ftdev-0 -- /usr/local/openldap/sbin/slapcat -n 1 > ftdev-0.slapcat-n1.data.20240426.1300.ldif
```

Pick a filename you like.  The above is one Jeff was using where he put in the date and minute (YYYYMMDD.HHMM) in the filename for convenience of knowing the age of the dump.

You only need to restore from one server to get the full db, presuming replication is functioning and both servers are in sync.  You may run from both to compare.  Note that the order of entries and the order of attributes in each entry may be in a different order between the servers, so the trivial unsorted diff may not be that helpful.

### Restore

#### Full restore from scratch

Certain DR scenarios, and ones when you want to ensure the database is restored to a fully clean state.

Here's one that Jeff was using during the April 2024 restore efforts.  This will replace the data DIT database from scratch using exactly what was in a previous LDIF backup from slapcat (see above).

1. Consider taking both nodes out of service (change the Selector on ftdev-svc Service to point to nothing real), and/or scale down fortress services so nothing is connecting to ftdev-svc.
1. Consider making a `slapcat` backup of this service _before_ the procedure (see above), so you can restore to it if the replacement isn't to your liking.
    * Or revert to the previous db files if you just renamed them/moved them aside.
1. Delete or rename the 2 mdb files for the data DIT database.
    * E.g. from the server pod, move the 2 database files into a "save-20240426" subfolder (YYYYMMDD date when this was first practiced) as an option for future reversion:
        * `kubectl exec -it ftdev-0 -- /bin/mkdir /usr/local/openldap/var/lib/openldap-data/save-20240426/`
        * `kubectl exec -it ftdev-0 -- /bin/mv /usr/local/openldap/var/lib/openldap-data/data.mdb /usr/local/openldap/var/lib/openldap-data/lock.mdb /usr/local/openldap/var/lib/openldap-data/save-20240426/`
    * Or from a debug pod (if you had this): 
        * `kubectl exec -it ftdev-0-debug-pod -- /bin/mkdir /usr/local/openldap/ftdev-0/var/lib/openldap-data/save-20240426/ 
        * `kubectl exec -it ftdev-0-debug-pod -- /bin/mv /usr/local/openldap/ftdev-0/var/lib/openldap-data/data.mdb /usr/local/openldap/ftdev-0/var/lib/openldap-data/lock.mdb /usr/local/openldap/ftdev-0/var/lib/openldap-data/save-20240426/`
    * Repeat this for ftdev-1.
        * `kubectl exec -it ftdev-1 -- /bin/mkdir /usr/local/openldap/var/lib/openldap-data/save-20240426/`
        * `kubectl exec -it ftdev-1 -- /bin/mv /usr/local/openldap/var/lib/openldap-data/data.mdb /usr/local/openldap/var/lib/openldap-data/lock.mdb /usr/local/openldap/var/lib/openldap-data/save-20240426/`
    * Note that the slapd process should maintain access to the files with open file descriptors while it remains running [citation needed].
1. Restart the pods.  The missing *mdb files will be autocreated upon slapd start.
    * `kubectl delete pods ftdev-0 ftdev-1`
        * Alternatively, you may kill the slapd process to trigger the pod to stop, and then automatically restart.
    * Watch them restart.  Note that it may take a few minutes for the second node to start.
1. Verify state of pods
    * `k get pods` # Have both pods started yet?  Are they in the Running state?
    * `k logs ftdev-0` # is syncrepl unhappy?  Probably will be for now
        ```
        662bed4b.10dfa919 0x7f2591c17600 syncprov_db_open: starting syncprov for suffix cn=config
        662bed4b.10e1dccd 0x7f25915f7700 conn=-1 op=0 syncprov_findcsn: mode=FIND_MAXCSN csn=
        662bed4b.10e7ea2b 0x7f2591c17600 syncprov_db_open: starting syncprov for suffix dc=ft-dev,dc=ais,dc=psu,dc=edu
        662bed4b.10f865b7 0x7f2591c17600 slapd starting
        662bed4b.11256c6d 0x7f11909ff700 slap_client_connect: URI=ldap://ftdev-1.ftdev.openldap.svc.cluster.local Error, ldap_start_tls failed (-1)
        662bed4c.000cdd89 0x7f11909ff700 do_syncrepl: rid=102 rc -1 retrying
        662bed88.1b3e3e35 0x7f11909ff700 slap_client_connect: URI=ldap://ftdev-1.ftdev.openldap.svc.cluster.local Error, ldap_start_tls failed (-1)
        662bed88.1b44e60d 0x7f11909ff700 do_syncrepl: rid=102 rc -1 retrying
        662beda5.31220df4 0x7f118bfff700 conn=1193 op=2 syncprov_op_search: got a persistent search with a cookie=rid=101,sid=002
        662beda5.31224d08 0x7f118bfff700 conn=1193 op=2 syncprov_findbase: searching
        662beda5.3122fab3 0x7f118bfff700 findbase failed! 32
        662beda6.07e07dbc 0x7f118bfff700 conn=1203 op=2 syncprov_op_search: got a persistent search with a cookie=rid=101,sid=002
        662beda6.07e0ba12 0x7f118bfff700 conn=1203 op=2 syncprov_findbase: searching
        662beda6.07e0f73d 0x7f118bfff700 findbase failed! 32
        662bedc4.009af19e 0x7f118affd700 slap_client_connect: URI=ldap://ftdev-1.ftdev.openldap.svc.cluster.local Error, ldap_start_tls failed (-1)
        662bedc4.009b782d 0x7f118affd700 do_syncrepl: rid=102 rc -1 retrying
        662bedc5.3707dfb2 0x7f118affd700 daemon: accept(6) failed errno=24 (Too many open files)
        ```
    * `k logs ftdev-1` # is syncrepl unhappy?  Probably will be for now
        ```
        662beda6.0703cc7c 0x7f9e0832d600 syncprov_db_open: starting syncprov for suffix cn=config
        662beda6.0707763a 0x7f9e07d0d700 conn=-1 op=0 syncprov_findcsn: mode=FIND_MAXCSN csn=
        662beda6.070d18da 0x7f9e0832d600 syncprov_db_open: starting syncprov for suffix dc=ft-dev,dc=ais,dc=psu,dc=edu
        662beda6.071a2005 0x7f9e0832d600 slapd starting
        662beda6.07b615f6 0x7f8a071ff700 do_syncrep1: rid=101 starting refresh (sending cookie=rid=101,sid=002)
        662beda6.07c072ad 0x7f8a071ff700 do_syncrep2: rid=101 LDAP_RES_SEARCH_RESULT
        662beda6.07c0c5e0 0x7f8a071ff700 do_syncrep2: rid=101 LDAP_RES_SEARCH_RESULT (32) No such object
        662beda6.07c0f037 0x7f8a071ff700 do_syncrep2: rid=101 (32) No such object
        662beda7.0009ff4c 0x7f8a071ff700 do_syncrepl: rid=101 rc -101 retrying
        662bede4.36561dde 0x7f8a071ff700 slap_client_connect: URI=ldap://ftdev-0.ftdev.openldap.svc.cluster.local Error, ldap_start_tls failed (-5)
        662bede4.36583e54 0x7f8a071ff700 do_syncrepl: rid=101 rc -5 retrying
        ```
    * `k exec -it ftdev-0 -- /usr/local/openldap/sbin/slapcat -n 1 | wc -c` # is this 0 bytes for an empty db?
    * `k exec -it ftdev-1 -- /usr/local/openldap/sbin/slapcat -n 1 | wc -c` # is this 0 bytes for an empty db?
    * `k exec -it ftdev-0 -- /usr/local/openldap/sbin/slapcat -n 1 | grep -c ^dn` # is this 0 records for an empty db?
    * `k exec -it ftdev-1 -- /usr/local/openldap/sbin/slapcat -n 1 | grep -c ^dn` # is this 0 records for an empty db?
1. Load DB: Load up _both_ servers will a full slapadd, because replication is not yet working.
    * See "Database backups in CyberArk" section below for options.
    * Options:
        * for the slapadd command:
            * Add the -v switch if you want to see verbose output, which includes every entry as it is being added.  Without, you will get a progress bar, which may be good enough for most cases.  You may want to run script(1) or redirect output to track which entries are added if you want that much detail.
            * Include the -w switch if you want slapadd to update the contextCSN value to the latest entryCSN value found in the database.  This is useful since slapcat will not get the latest contextCSN values from a running slapd server process (that's in memory only until it exits, or may do periodic saves).  That said, you may still need to do the later step to touch replication into working anyway, so this switch or its absence may not impact you much here.
            * -n switch to slapadd matches what it means for slapcat.  Use 1 to indicate DB #1, which we currently have configured for the data DIT.  0 is for cn=config.
    * e.g. You can use the version from Tuesday, before we had problems with the mismatch fortress admin password causing "Too many open files" condition.
        * `k cp ftdev-1.slapcat.20240423.1358 ftdev-0:root/ftdev-1.slapcat.20240423.1358`
        * `k cp ftdev-1.slapcat.20240423.1358 ftdev-1:root/ftdev-1.slapcat.20240423.1358`
        * `k exec -it ftdev-0 -- /usr/local/openldap/sbin/slapadd -n 1 -F /usr/local/openldap/etc/openldap/slapd.d/ -w -l root/ftdev-1.slapcat.20240423.1358`
        * `k exec -it ftdev-1 -- /usr/local/openldap/sbin/slapadd -n 1 -F /usr/local/openldap/etc/openldap/slapd.d/ -w -l root/ftdev-1.slapcat.20240423.1358`
    * or from Friday, before Jeff did anything with dev
        * `k cp ftdev-1.slapcat-n1.20240419.1749.ldif ftdev-0:root/ftdev-1.slapcat-n1.20240419.1749.ldif`
        * `k cp ftdev-1.slapcat-n1.20240419.1749.ldif ftdev-1:root/ftdev-1.slapcat-n1.20240419.1749.ldif`
        * `k exec -it ftdev-0 -- /usr/local/openldap/sbin/slapadd -n 1 -F /usr/local/openldap/etc/openldap/slapd.d/ -w -l root/ftdev-1.slapcat-n1.20240419.1749.ldif`
        * `k exec -it ftdev-1 -- /usr/local/openldap/sbin/slapadd -n 1 -F /usr/local/openldap/etc/openldap/slapd.d/ -w -l root/ftdev-1.slapcat-n1.20240419.1749.ldif`
1. Reverify state of pods
    * Above commands.  Plus the following:
    * Check contextCSN values; do they match between the servers? `k exec -it ftdev-0 -- /usr/local/openldap/bin/ldapsearch -H ldapi:// -Y EXTERNAL -b dc=ft-dev,dc=ais,dc=psu,dc=edu -s base contextcsn | grep -i ^contextcsn ; k exec -it ftdev-1 -- /usr/local/openldap/bin/ldapsearch -H ldapi:// -Y EXTERNAL -b dc=ft-dev,dc=ais,dc=psu,dc=edu -s base contextcsn | grep -i ^contextcsn`
1. Touch replication so it starts to work.  Modify something to update the entry's entryCSN to newer than the other server has for latest contextCSN, which will trigger replicaiton to run in that direction.
    * `k cp ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again ftdev-0:root/ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again`
    * `k cp ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again ftdev-1:root/ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again`
    * `k exec -it ftdev-0 -- /usr/local/openldap/bin/ldapmodify -H ldapi:// -Y EXTERNAL -f root/ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again`
    * Wait a minute and verify replication worked that way (see above commands).
        * Note that in this unique state, the contextCSN value for the server that wasn't just updated may disappear.  This is normal.
        ```
        : ⎈:swe-acceptance:openldap jcd@I3-C02Z315ELVDR:2024-04-26.15:00:44 0 ~/tmp/ftprod; k exec -it ftdev-0 -- /usr/local/openldap/bin/ldapsearch -H ldapi:// -Y EXTERNAL -b dc=ft-dev,dc=ais,dc=psu,dc=edu -s base contextCSN | grep -i ^con ; k exec -it ftdev-1 -- /usr/local/openldap/bin/ldapsearch -H ldapi:// -Y EXTERNAL -b dc=ft-dev,dc=ais,dc=psu,dc=edu -s base contextCSN | grep -i ^con
        Defaulted container "openldap" out of: openldap, openldap-exporter, init-ldif (init), init-tls (init)
        contextCSN: 20240426190044.159354Z#000000#001#000000
        contextCSN: 20240426184357.227823Z#000000#002#000000
        Defaulted container "openldap" out of: openldap, openldap-exporter, init-ldif (init), init-tls (init)
        contextCSN: 20240426190044.159354Z#000000#001#000000
        contextCSN: 20240426184357.227823Z#000000#002#000000
        : ⎈:swe-acceptance:openldap jcd@I3-C02Z315ELVDR:2024-04-26.15:00:50 0 ~/tmp/ftprod; k logs ftdev-1
        ...
        662bf88a.0efabed7 0x7f89f58fc700 conn=1531 op=27652 do_compare: get_ctrls failed
        662bf88a.107e198c 0x7f8a049fa700 conn=1531 op=27656 do_compare: get_ctrls failed
        662bf88a.1475e8f2 0x7f8a071ff700 conn=1531 op=27660 do_compare: get_ctrls failed
        662bf88a.15e10080 0x7f89f4dfa700 conn=1531 op=27664 do_compare: get_ctrls failed
        662bf88a.195a0a94 0x7f8a054fc700 conn=1531 op=27668 do_compare: get_ctrls failed
        662bf88d.21015ad7 0x7f8a049fa700 conn=1531 op=27679 do_compare: get_ctrls failed
        662bf88d.21038943 0x7f89f58fc700 conn=1458 op=9419 do_compare: get_ctrls failed
        662bf88d.216ad2fa 0x7f8a049fa700 conn=1531 op=27682 do_compare: get_ctrls failed
        662bf88d.245b8822 0x7f8a049fa700 conn=1464 op=4438 do_compare: get_ctrls failed
        662bf88d.24cbd8a9 0x7f89f4dfa700 conn=1464 op=4445 do_compare: get_ctrls failed
        662bf88d.24e518d4 0x7f8a054fc700 conn=1464 op=4447 do_compare: get_ctrls failed
        662bf88d.250a3532 0x7f8a049fa700 conn=1458 op=9487 do_compare: get_ctrls failed
        662bf88d.256cccac 0x7f8a054fc700 conn=1817 op=17 do_compare: get_ctrls failed
        ```
    * Repeat in the opposite direction:
    * `k exec -it ftdev-1 -- /usr/local/openldap/bin/ldapmodify -H ldapi:// -Y EXTERNAL -f root/ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again`
    * Wait a minute and verify replication worked that way (see above commands).
        * Now there should be two contextCSN values, more recent than the backup, and both servers should be in sync; value 001 should match on both servers (with a timestamp in zulu time that corresponds to your first change); value 002 should match on both servers (corresponding to your second change).
        
        ```
        : ⎈:swe-acceptance:openldap jcd@I3-C02Z315ELVDR:2024-04-26.14:59:50 0 ~/tmp/ftprod; k cp ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again ftdev-0:root/ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again
        Defaulted container "openldap" out of: openldap, openldap-exporter, init-ldif (init), init-tls (init)
        : ⎈:swe-acceptance:openldap jcd@I3-C02Z315ELVDR:2024-04-26.15:00:08 0 ~/tmp/ftprod; k exec -it ftdev-0 -- /usr/local/openldap/bin/ldapmodify -H ldapi:// -Y EXTERNAL -f root/ftdev-1.slapcat.20240423.1358.baseEntry_modify_o_back_again
        Defaulted container "openldap" out of: openldap, openldap-exporter, init-ldif (init), init-tls (init)
        SASL/EXTERNAL authentication started
        SASL username: gidNumber=0+uidNumber=0,cn=peercred,cn=external,cn=auth
        SASL SSF: 0
        modifying entry "dc=ft-dev,dc=ais,dc=psu,dc=edu"
        
        : ⎈:swe-acceptance:openldap jcd@I3-C02Z315ELVDR:2024-04-26.15:00:44 0 ~/tmp/ftprod; k exec -it ftdev-0 -- /usr/local/openldap/bin/ldapsearch -H ldapi:// -Y EXTERNAL -b dc=ft-dev,dc=ais,dc=psu,dc=edu -s base contextCSN | grep -i ^con ; k exec -it ftdev-1 -- /usr/local/openldap/bin/ldapsearch -H ldapi:// -Y EXTERNAL -b dc=ft-dev,dc=ais,dc=psu,dc=edu -s base contextCSN | grep -i ^con
        Defaulted container "openldap" out of: openldap, openldap-exporter, init-ldif (init), init-tls (init)
        contextCSN: 20240426190044.159354Z#000000#001#000000
        contextCSN: 20240426184357.227823Z#000000#002#000000
        Defaulted container "openldap" out of: openldap, openldap-exporter, init-ldif (init), init-tls (init)
        contextCSN: 20240426190044.159354Z#000000#001#000000
        contextCSN: 20240426184357.227823Z#000000#002#000000
        
        : ⎈:swe-acceptance:openldap jcd@I3-C02Z315ELVDR:2024-04-26.15:00:50 0 ~/tmp/ftprod; k logs ftdev-0 --tail=10
        Defaulted container "openldap" out of: openldap, openldap-exporter, init-ldif (init), init-tls (init)
        662bfa37.39adf66d 0x7f116cdfa700 syncrepl_entry: rid=102 ftOpNm=create.nickname,ftObjNm=cpr.person,ou=Permissions,ou=RBAC,dc=ft-dev,dc=ais,dc=psu,dc=edu
        662bfa37.39ae7b21 0x7f116cdfa700 slap_queue_csn: queueing 0x7f114c116c80 20240426190215.954776Z#000000#002#000000
        662bfa37.39aeee12 0x7f116cdfa700 conn=-1 op=0 syncprov_matchops: recording uuid for dn=ftOpNm=create.nickname,ftObjNm=cpr.person,ou=Permissions,ou=RBAC,dc=ft-dev,dc=ais,dc=psu,dc=edu on opc=0x7f114c0055c0
        662bfa37.39afbb40 0x7f116cdfa700 conn=2201 op=2 syncprov_matchops: skipping original sid 002
        662bfa37.39c74c90 0x7f116cdfa700 conn=2201 op=2 syncprov_matchops: skipping original sid 002
        662bfa37.39c80dc0 0x7f116cdfa700 slap_graduate_commit_csn: removing 0x7f114c116c80 20240426190215.954776Z#000000#002#000000
        662bfa37.39c884bb 0x7f116cdfa700 syncrepl_entry: rid=102 be_modify ftOpNm=create.nickname,ftObjNm=cpr.person,ou=Permissions,ou=RBAC,dc=ft-dev,dc=ais,dc=psu,dc=edu (0)
        662bfa37.39c8ebba 0x7f116cdfa700 slap_queue_csn: queueing 0x7f114c10d740 20240426190215.954776Z#000000#002#000000
        662bfa37.39de558e 0x7f116cdfa700 slap_graduate_commit_csn: removing 0x7f114c10d740 20240426190215.954776Z#000000#002#000000
        662bfa38.019ad565 0x7f116d5fb700 conn=2297 op=126 do_compare: get_ctrls failed
        : ⎈:swe-acceptance:openldap jcd@I3-C02Z315ELVDR:2024-04-26.15:02:16 0 ~/tmp/ftprod; k logs ftdev-1 --tail=10
        Defaulted container "openldap" out of: openldap, openldap-exporter, init-ldif (init), init-tls (init)
        662bfa42.2ed60327 0x7f8a071ff700 conn=1458 op=17616 do_compare: get_ctrls failed
        662bfa42.3076644d 0x7f89edbfd700 conn=1458 op=17620 do_compare: get_ctrls failed
        662bfa42.321bd117 0x7f8a071ff700 conn=1458 op=17624 do_compare: get_ctrls failed
        662bfa42.3389a641 0x7f89edbfd700 conn=1458 op=17628 do_compare: get_ctrls failed
        662bfa42.3533ceab 0x7f8a071ff700 conn=1458 op=17632 do_compare: get_ctrls failed
        662bfa42.366464aa 0x7f89edbfd700 conn=1458 op=17636 do_compare: get_ctrls failed
        662bfa42.38af2043 0x7f89ec8fa700 conn=1458 op=17640 do_compare: get_ctrls failed
        662bfa42.38cc1081 0x7f89edbfd700 conn=1531 op=28488 do_compare: get_ctrls failed
        662bfa42.3a00cab8 0x7f8a054fc700 conn=1531 op=28492 do_compare: get_ctrls failed
        662bfa42.3a01e778 0x7f89ed0fb700 conn=1458 op=17644 do_compare: get_ctrls failed
        ```
1. Reverify state of pods
1. Change the password in ldap for cn=fortress-service,ou=DSA,dc=ft-dev,dc=ais,dc=psu,dc=edu and/or FORTRESS_ADMIN_PASS in SS so that they match.
1. Return the nodes back into service (change the Selector on ftdev-svc Service to point to what they were), and/or scale back the fortress services to 1 to test, restart psu security operator, then back up to full.
1. Test Fortress app.

Verify password is the same on both servers:
```
k exec -it ftdev-0 -- /usr/local/openldap/bin/ldapsearch -H ldapi:// -Y EXTERNAL -b cn=fortress-service,ou=DSA,dc=ft-dev,dc=ais,dc=psu,dc=edu -s base userPassword
k exec -it ftdev-1 -- /usr/local/openldap/bin/ldapsearch -H ldapi:// -Y EXTERNAL -b cn=fortress-service,ou=DSA,dc=ft-dev,dc=ais,dc=psu,dc=edu -s base userPassword
```

## Database backups in CyberArk


