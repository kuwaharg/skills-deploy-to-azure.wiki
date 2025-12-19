- [Atlantis](#atlantis)
  - [Setup](#setup)
    - [Prerequisites](#prerequisites)
      - [Create IAM role in AWS](#create-iam-role-in-aws)
      - [Setup Service account in Sailpoint IdentityIQ](#setup-service-account-in-sailpoint-identityiq)
      - [Configure Gitlab](#configure-gitlab)
        - [Create Gitlab account](#create-gitlab-account)
        - [Grant service account access to repositories](#grant-service-account-access-to-repositories)
        - [Configure webhook](#configure-webhook)
        - [Create personal access token](#create-personal-access-token)
    - [Configuration of Atlantis in k8s](#configuration-of-atlantis-in-k8s)
      - [Flux configuration](#flux-configuration)
      - [Create sealed secrets](#create-sealed-secrets)
        - [AWS Credentials](#aws-credentials)
        - [Git configuration](#git-configuration)
    - [Configuration of Atlantis in the Terraform repo](#configuration-of-atlantis-in-the-terraform-repo)
  - [Testing](#testing)
  - [Usage](#usage)
  - [How to use Atlantis](#how-to-use-atlantis)
  - [Environments](#environments)
    - [Service Account Credentials](#service-account-credentials)

# Atlantis
[Atlantis](https://www.runatlantis.io/) is an application to enable pull request automation for Terraform. In our environment, it currently runs containerized in a Kubernetes cluster.

It requires AWS credentials within the AWS account that it will be used to interact with, as well as Gitlab credentials to interact with the Terraform repository.

## Setup
The setup guide assumes that a Terraform code repository exists and has been configured with AWS already. An example would be: https://git.psu.edu/webapp-infra/services/kubernetes/terraform/tf-up-psit-apppl-contain-srv-dev

### Prerequisites
#### Create IAM role in AWS
In the Terraform code repository for the account, add the `tf-aws-atlantis-role` module.
> See https://git.psu.edu/eit/activemq/tf-aws-up-psit-app-platforms-amq-live/-/merge_requests/47 as an example.

Add the appropriate outputs as well.
> See https://git.psu.edu/eit/activemq/tf-aws-up-psit-app-platforms-amq-live/-/merge_requests/48/ as an example

This will need to be applied to the infrastructure using Terragrunt on a local workstation first. Provision it like so:
```sh
$ terragrunt init && terragrunt plan
```

If everything is satisfactory, run the apply to actually create it:
```sh
$ terragrunt apply
```

Grab the AWS credentials from the output:
```sh
$ terragrunt plan && terragrunt output -json | grep atlantis -a10
```

Or alternatively, if you have `jq` installed:
```sh
$ terragrunt output -json | jq -r '.atlantis_iam_access_key_id.value[0]' # this is the AWS access key ID that will be used for the AWS credentials step (`aws_access_key_id`)
$ terragrunt output -json | jq -r '.atlantis_iam_access_key_secret.value[0]' # this is the AWS access key secret that will be used for the AWS credentials step (`aws_secret_access_key`)
```
#### Setup Service account in Sailpoint IdentityIQ
Next, we'll need a service account. This allows Atlantis to interact directly with Gitlab.

Go to https://identityiq.psu.edu/identityiq/home.jsf to create a service account. Ensure that you create one for AAD usage.

Make sure that you write down the username and password for the service account, as we'll need to use the credentials to login to Gitlab later (and from now on). The password cannot be recovered or reset very easily.
> TODO: We should consider storing the service account credentials in CyberArk

#### Configure Gitlab
There are several items that need to be configured in Gitlab to aid in the setup for Atlantis:
* Granting the service account access to Git repositories, including any git.psu.edu-hosted Terraform modules that may be referenced in Terraform code
* A webhook to allow Gitlab merge requests (MRs) in the repo to interact with Atlantis itself
  * A secret to secure access to the webhook (`gitlab_secret`)
* A token for the service account to interact with Gitlab on our behalf (`gitlab_token`)
  * > NOTE: For all new tokens created in Gitlab, there will be an expiration date

The outputs from this step that we'll need for the next Atlantis configuration steps are `gitlab_secret` and `gitlab_token`.

##### Create Gitlab account
In order for the account to exist in Gitlab, you must first login to Gitlab using the service account.

Login to [Gitlab](https://git.psu.edu) as the service account created in the previous step.

You should be at the Microsoft sign in screen. Enter the service account as the username. For example, `aad_ff682476745a42d2@psu.edu`:

![Login screen](screenshots/atlantis/login-1.png)

##### Grant service account access to repositories

Then, logged into Gitlab as your personal work account, grant the service account access to the Git repositories that it will need access to.

The service account needs to have at least `developer` permissions for any Terraform module it references, and `maintainer` permissions for the Terraform code repository.

> Tip: It may be easier to give the account access to a group of repositories/projects in Gitlab, rather than individual repositories
> Example: https://git.psu.edu/webapp-infra/services/kubernetes/terraform-modules

Example of permissions for a Terraform module:

![Permissions for Terraform module](screenshots/atlantis/permissions-1.png)

Example of permissions for a Terraform code repository:

![Permissions for Terraform code repository](screenshots/atlantis/permissions-2.png)

##### Configure webhook
Next, go into the settings of the Terraform code repository and access the Webhooks section:

![Webhook settings](screenshots/atlantis/webhooks-1.png)


Click "Add new webhook":

![Add new webhook](screenshots/atlantis/webhooks-2.png)

Type in the URL of the ingress URL that you plan to use for Atlantis (this will get configured later).

Add a secret token of your choice. This is used to secure access to the webhook and will be used for `gitlab_token` later.

Ensure that the following triggers are enabled:
* Push events
* Comments
* Merge request events

Ensure that SSL verification is enabled.

Then click Save changes.

![Webhook configuration](screenshots/atlantis/webhooks-3.png)

##### Create personal access token
This token is required to allow the service account to programatically interact with Gitlab, such as cloning repositories (Terraform modules in this case) and allowing Atlantis to update Terraform code repositories.

Login to Gitlab as the service account


Go to User Settings -> Access Tokens:

![User access tokens](screenshots/atlantis/pat-1.png)


Click add new token:

![Add new token](screenshots/atlantis/pat-2.png)


Create a personal access token with the `api` scope using an expiration date as far in the future as possible:

![Add a personal access token](screenshots/atlantis/pat-3.png)

### Configuration of Atlantis in k8s
With the preqreuisites taken care of, we can finally get to configuring Atlantis itself.

#### Flux configuration
See https://git.psu.edu/k8s/flux/v2/flux-util-prod-a/-/merge_requests/20 as an example of Flux configuration setup for Atlantis.


In the `repoConfig` section of the HelmRelease, ensure that any AWS ARNs are reflect the AWS Account connected to the Terraform code repository.

For example, in the ARN `arn:aws:iam::215364303875:role/atlantis-role`, 215364303875 is the AWS account (you can find this number at https://login.aws.psu.edu)

#### Create sealed secrets
Assuming the namespace has been created, you can now create the sealed secrets. If not, then you'll need to modify the Flux configuration so that it at least creates the namespace for now.

After the initial MR (to setup the namespace as well), you'll need to create the sealed secrets.

See https://git.psu.edu/k8s/flux/v2/flux-util-prod-a/-/merge_requests/21 as an example.

##### AWS Credentials
Create the following file:
```sh
# aws-creds
[default]
aws_access_key_id=CHANGEME
aws_secret_access_key=CHANGEME
region=us-east-1
```
Replace the `CHANGEME` values with the values obtained from the AWS IAM Role steps from earlier. Save this into the file `/tmp/aws-creds`

##### Git configuration
Create the following file:
```sh
# gitconfig
[url "https://oauth2:TOKEN_GOES_HERE@git.psu.edu/"]
	insteadOf = ssh://git@git.psu.edu/
```
Replace `TOKEN_GOES_HERE` with the value from `gitlab_token`.
Save this into the file `/tmp/gitconfig`

Save the following script as `/tmp/atlantis-seals2.sh`:
```sh
#!/bin/bash
set -x

cluster=$2
name=$3
gitlab_secret=$4
gitlab_token=$5

seals2 -n atlantis -c $cluster -s atlantis-gitlab-secrets-$name -C -- --from-literal=gitlab_secret="$gitlab_secret"
seals2 -n atlantis -c $cluster -s atlantis-gitlab-secrets-$name -C -- --from-literal=gitlab_token="$gitlab_token"
seals2 -n atlantis -c $cluster -s atlantis-aws-creds-$name -C -- --from-file=/tmp/aws-creds
seals2 -n atlantis -c $cluster -s atlantis-gitconfig-$name -C -- --from-file=/tmp/gitconfig

rm -f /tmp/aws-creds
rm -f /tmp/gitconfig

```

Then run the script with the cluster name, instance name, `gitlab_secret` and `gitlab_token` as parameters to the script. For example:
`bash /tmp/atlantis-seals2.sh -- util-prod amq ABC XYZ`

where:
* util-prod is the cluster
* amq is the Atlantis instance name
* ABC is the `gitlab_secret`
* XYZ is the `gitlab_token`

### Configuration of Atlantis in the Terraform repo
In the Terraform code repository, you'll need to create a file called `atlantis.yaml` that lists the directories that it can interact with.

For example:
```sh
version: 3
automerge: true
projects:
- dir: us-east-1/amazonmq/prod
- dir: us-east-1/amazonmq/qa
- dir: us-east-1/dynamodb
- dir: us-east-1/s3
- dir: us-east-1/splunklogs
- dir: us-east-1/vpc
- dir: global/route53
- dir: global/iam
```
See https://git.psu.edu/eit/activemq/tf-aws-up-psit-app-platforms-amq-live/-/blob/main/atlantis.yaml as an example


## Testing
In the Gitlab webhooks section of the repository, click on Test and select "Push Events" to make sure everything is still working:

![Webhooks](screenshots/atlantis/test-1.png)


 It should return HTTP status code 200:

![Webhook test result](screenshots/atlantis/test-2.png)



## Usage
```sh
atlantis plan
```
## How to use Atlantis
Atlantis can automatically apply Terragrunt changes in response to merge requests.

Assuming changes have been made to a repository, pushed and a merge request created - Atlantis will detect the new branch and the changes in the MR.

After a review of the changes made, you can apply the changes by going to the comment section of the MR and run the atlantis command. The Atlantis command will trigger Terragrunt workflows:

Note: Command syntax:
```sh  
atlantis plan -d path/to/the/terragrunt/configuration/directory/
atlantis apply -d path/to/the/terragrunt/configuration/directory/
```
If changes were made for an s3 bucket for example, make sure to specify the path to the s3 bucket folder in the repository and write the below command in the comment section then CLICK on the Comment button and this will trigger a Terragrunt Plan:
```sh
atlantis plan -d us-east-1/aws-s3-bucket
```
![Comment and Click](atlantis-comment.png)

Example output: showing what changes will be made

![example](screenshot-output.png)

After reviewing the MR and you are fine with the changes then you can run the apply command and Clicking on the comment button.
```sh
atlantis apply -d us-east-1/aws-s3-bucket
```
When the apply is complete, Atlantis will automatically merge the MR.




## Environments
| Environment   	| Repo                                                                                            	| Service Account Name 	| Service Account PSU ID 	| Service Account Owner 	| Gitlab Personal Access Token (PAT) Expiration Date 	| 
|---------------	|-------------------------------------------------------------------------------------------------	|----------------------	|------------------------	|-----------------------	|----------------------------------------------------	|
| AMQ - Dev     	| https://git.psu.edu/webapp-infra/services/kubernetes/terraform/tf-up-psit-apppl-contain-srv-dev 	| aad_ff682476745a42d2 	| D10001493              	| pmb5725               	| 12/19/2024                                         	|
| K8s - Dev     	| https://git.psu.edu/webapp-infra/services/kubernetes/terraform/tf-up-psit-apppl-contain-srv-dev 	| aad_ff682476745a42d2 	| D10001493              	| pmb5725               	| 12/19/2024                                         	|
| AMQ - QA/Prod 	| https://git.psu.edu/eit/activemq/tf-aws-up-psit-app-platforms-amq-live                          	| aad_52a516a4a3674fc8 	| D10001508              	| pmb5725               	| 12/19/2024                                         	|
| k8s - QA         | https://git.psu.edu/webapp-infra/services/kubernetes/terraform/tf-up-psit-apppl-contain-srv-qa     | aad_f90060c4b0404140  | D10001512               | npn5274                 | 01/17/2025
| k8s-prod         | https://git.psu.edu/webapp-infra/services/kubernetes/terraform/tf-up-psit-apppl-contain-srv        | aad_4f6184aba1ea4bad  | D10001516               | npn5274             | 01/02/2025       


### Service Account Credentials
The credentials for service accounts should be stored in [AWS Systems Manager - Parameter Store](https://us-east-1.console.aws.amazon.com/systems-manager/parameters?region=us-east-1&tab=Table) (as SecureString/encrypted) in their respective AWS accounts in `/Atlantis/service_account/{account name}`.

Login to http://login.aws.psu.edu/ first before clicking the link above.