#!/bin/sh
#
# Package up the cert per https://git.psu.edu/webapp-infra/services/kubernetes/prod-services/-/blob/master/auxiliary-services/Nexus.md?ref_type=heads#how-to-renew-the-ssl-certificate
# Installed to /etc/acme/renewal-hooks/deploy/package-cert-and-restart-nexus.sh on nexus-p03.ci.psu.edu
#
# 2024-11-06 jcd

# This script should run after a new cert is renewed for nexus.ci.psu.edu (nexus.util.k8s.psu.edu will be renewed as part of the *.util.k8s.psu.edu wildcard cert that needs a manual renewal).

NONCE=`ls /etc/acme/archive/nexus.ci.psu.edu/cert*.pem 2>&1 | sort | tail -n 1 | sed 's@/etc/acme/archive/nexus.ci.psu.edu/cert@@;s@.pem@@'`
if [[ ! "$NONCE" =~ ^[0-9]+$ ]]; then
	echo "Failed to find recent cert file, aborting"
	exit 1
fi

# files certbot gets us
CERT=/etc/acme/archive/nexus.ci.psu.edu/cert${NONCE}.pem
KEY=/etc/acme/archive/nexus.ci.psu.edu/privkey${NONCE}.pem
CHAIN=/etc/acme/archive/nexus.ci.psu.edu/chain${NONCE}.pem
FULLCHAIN=/etc/acme/archive/nexus.ci.psu.edu/fullchain${NONCE}.pem
# files we create
ROOTEDCHAIN=/etc/acme/archive/nexus.ci.psu.edu/rootedchain${NONCE}.pem
PKCS12=/etc/acme/archive/nexus.ci.psu.edu/all${NONCE}.p12
JKSFOLDER=/opt/sonatype-work/nexus3/etc/keystore
JKSTMP=$JKSFOLDER/keystore.new
JKSFILE=$JKSFOLDER/keystore.jks

KEYSTOREPASSWORD=`grep KeyStorePassword /opt/sonatype-work/nexus3/etc/jetty-https.xml | sed 's@.*KeyStorePassword">@@;s@</Set>@@'`
export KEYSTOREPASSWORD

if [ ! -f $CERT ]; then
	echo "Cannot verify recent cert file exists ($CERT)"
	exit 1
fi
if [ ! -f $KEY ]; then
	echo "Cannot verify recent key file exists ($KEY)"
	exit 1
fi
if [ ! -f $CHAIN ]; then
	echo "Cannot verify recent chain file exists ($CHAIN)"
	exit 1
fi
if [ ! -f $FULLCHAIN ]; then
	echo "Cannot verify recent fullchain file exists ($FULLCHAIN)"
	exit 1
fi
if [ -f $JKSTMP ]; then
	rm -f $JKSTMP
fi

# Step 0. Create a chain (-CAfile) file that `openssl pkcs12` will want to use: i.e. one that includes all Issuer certs (so include the root)
# since even the ECC certs certbot is getting us have a chain that terminate with the old RSA "AAA" cert, grab that
cat $CHAIN /etc/pki/ca-trust/extracted/pem/directory-hash/AAA_Certificate_Services.pem > $ROOTEDCHAIN

# Step 1. compile a PKCS12 file from the files obtained from certbot
# openssl pkcs12 -export -in nexus_ci_psu_edu_cert.cer -inkey nexus.ci.psu.edu.key -out nexuscert.p12 -name nexus.ci.psu.edu -CAfile nexus_ci_psu_edu_interm.cer -caname root -chain
# sudo openssl pkcs12 -export -in /etc/acme/live/nexus.ci.psu.edu/cert.pem -inkey /etc/acme/live/nexus.ci.psu.edu/privkey.pem -out /etc/acme/archive/nexus.ci.psu.edu/cert1.p12 -name nexus.ci.psu.edu -CAfile /etc/acme/archive/nexus.ci.psu.edu/chain_ecc_root.pem -chain
openssl pkcs12 -export -in $CERT -inkey $KEY -out $PKCS12 -name nexus.ci.psu.edu -CAfile $ROOTEDCHAIN -caname root -chain -passin env:KEYSTOREPASSWORD -passout env:KEYSTOREPASSWORD

# Step 2. convert to JKS
# keytool -importkeystore -srckeystore nexuscert.p12 -destkeystore nexus.ci.psu.edu.jks -deststoretype jks
keytool -importkeystore -srckeystore $PKCS12 -destkeystore $JKSTMP -deststoretype jks -srcstorepass:env KEYSTOREPASSWORD -deststorepass:env KEYSTOREPASSWORD

# Step 3. set proper ownership
chown nexus:nexus $JKSTMP

# Step 4. jockey into place - restart if successful
echo "Replacing JKS file ($JKSFILE) and restarting nexus..."
mv $JKSFILE $JKSFOLDER/keystore-`date +%Y%m%d-%H%M%S`.old && mv $JKSTMP $JKSFILE && systemctl restart nexus && echo "Restarted" || echo "Failed"
systemctl status nexus
