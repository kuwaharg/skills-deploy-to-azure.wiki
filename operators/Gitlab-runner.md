# Gitlab-runner
[[_TOC_]]

# About
GitLab Runner is an application that works with GitLab CI/CD to run jobs in a pipeline
More information about them can be found here: https://docs.gitlab.com/runner/

## Documentation
### GitLab runners in K8s
https://docs.gitlab.com/runner/install/kubernetes-agent.html
https://docs.gitlab.com/runner/install/kubernetes.html

# Our Environment

## Deployment
GitLab runners are installed on the `util-prod` and `swe-acceptance` they support the runners for all k8s environments on-prem and in AWS.

### Runners
| Runner Name | For Repo/Project | K8s Cluster Runner is on | Link to runner's config | 
|------|--------------|---------|---------|
| gitlab-wa-maven-runner-gitlab-runner | https://git.psu.edu/encs-voip-features-app/voipservicesportal | util-prod | https://git.psu.edu/k8s/flux/flux-util-prod-a/-/tree/master/gitlab/maven | 
| docker-group | https://git.psu.edu/ais-swe/docker | swe-acceptance | 
| eit-group-runner | https://git.psu.edu/eit | swe-acceptance 
| gitlab-ct-flux-group | https://git.psu.edu/ct-flux | swe-acceptance |
| gitlab-eio-swe-alexa-group | https://git.psu.edu/swe-alexa | swe-acceptance |
| gitlab-eio-swe-golang-group | https://git.psu.edu/swe-golang | swe-acceptance |
| gitlab-eio-swe-group-maven | https://git.psu.edu/ais-swe | swe-acceptance |
| gitlab-eio-swe-group | https://git.psu.edu/ais-swe | swe-acceptance |
| gitlab-eit-tfmodules-aws | https://git.psu.edu/eit/terraform-modules | swe-acceptance |
| gitlab-k8s-group | https://git.psu.edu/k8s | swe-acceptance |
| shibboleth-poc | https://git.psu.edu/docker/shib-idp | swe-acceptance |

## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

## Components
**TODO:** What are the components to make the operator/service work? For example, other services (internal/external), PVCs, certificates, etc.

## Dependencies
**TODO:** What services are dependent on this operator/services

## Repositories
**TODO:** What repositories are related to this operator/service? 

Examples:
- Helm Charts
- Flux Repos
- Docker Repo
- Developer Code
- Harbor/Nexus Registry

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

# Maintenance
## Duties
**TODO:** Outline what teams/people are responsible for the care and feeding for the operator/service components.

## Upgrades
### Upgrading git-lab runners

Prepare for upgrading:
1. First identify the chart version you wish to upgrade to.
1. Locate an updated runner registration token for the repo the runner supports (see table above)
    1. Go to the repo/project the runner supports in GitLab
    1. In the left hand side, go to Settings > CI/CD and expand the Runners section.
    1. Copy the registration token  Pro Tip: Since there is a space 

Update YAML files:
1. Edit the helm release for the runner you wish to update
1. [Seal registration token](https://git.psu.edu/swe-admin/swe-site/-/wikis/seal/seals2) and update the runner secret with a new registration token.
    1. The secret you are sealing will be something like this: `runnerRegistrationToken: GR109glknioansng3903skagbns`
1. Save, Add, Commit, push those changes in the git repo

Monitor deployment & Testing (Needs refinement): 
1. Make sure the pod has successfully deployed.
1. Test the gitlab runner by...

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

### Adding a new runner
1. Register the new token

`curl --request POST "https://gitlab.example.com/api/v4/runners" --form "token=<registration_token>" --form "description=test-1-20150125-test" --form "tag_list=ruby,mysql,tag1,tag2"`

2. Create a sealedsecret for the group runner.  [example](https://git.psu.edu/k8s/flux-qa/blob/master/flux/gitlab/eio-swe-golang-group-runner-values.yaml)

3.  Create the gitlab runner helmrelease. [example](https://git.psu.edu/k8s/flux-qa/blob/master/flux/gitlab/eio-swe-golang-group-runner.yaml)


## Troubleshooting

### Env variables are getting overwritten
There could be CI/CD variables defined at the project or group level that are overriding ones set in your .  **NOTE:** You may need an person with owner or maintainer rights to view/change these variables.
- [How to view a project's variables](https://docs.gitlab.com/ee/ci/variables/#view-all-group-level-variables-available-in-a-project)
- [Project CI/CD variables](https://docs.gitlab.com/ee/ci/variables/#add-a-cicd-variable-to-a-project)
- [Group CI/CD variables](https://docs.gitlab.com/ee/ci/variables/#add-a-cicd-variable-to-a-group)

### Viewing the gitlab operator log in action:  
You can see what the gitlab operator is doing by using [stern](https://github.com/wercker/stern).
1. Make sure you have 'kubectx' to the appropriate cluster the runner is on (swe-acceptance or util-prod)
2. Run the following `stern -n gitlab <gitlab operator name>` to see the logs.
3. To stop, use `^C` to exit.

### Viewing the actual runner logs in action
You can see what the actual runner is doing two ways.

One is by looking at the repo's ['Jobs' in gitlab](https://docs.gitlab.com/ee/ci/jobs/) and watching it.

The second is by using [stern](https://github.com/wercker/stern).  Here is how to do that:
1. Make sure you have `kubectx` to the appropriate cluster the runner is on (`swe-acceptance` or `util-prod`)
2. Use `kubectl get pods -n` to identify the runner you are interested in.
   1. TODO: Add hint on how to identify which one to look at.
3. Run the following `stern -n gitlab <gitlab operator name>` to see the logs.
4. To stop, use `^C` to exit.

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.