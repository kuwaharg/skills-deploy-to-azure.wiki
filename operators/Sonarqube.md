# Operator/Service Name
[[_TOC_]]

# About
**TODO:** Short introduction about this operator/service.  What it is, how it is used, why is it important/needed.

## Documentation
**TODO:** Links to internal/external documentation to the operator/service, such as vendor docs, meeting notes, videos, etc. that may be helpful for the reader.

# Our Environment

## Deployment
This application is depoyed in the acceptance cluster.

## Access
**TODO:** How do we access the operator/service?  Groups/UMGs, Links to operator/service dashboards, webpages, etc. to the operator/service itself.

### How to add user

1) Create the user in sonarqube using the info below as a guide.  They will be automatically added to the sonar-users group in the application
  - Login: < username i.e. bob232 >
  - Name: < person's name >
  - Email: < person full email address i.e. bob232@psu.edu >
  - Password: < random-non-guessable-string-they-will-not-use >

2) Use the API to switch the account to use SAML
   1) First obtain a user token from Sonarqube.  [Docs on this are here](https://docs.sonarsource.com/sonarqube/9.8/user-guide/user-account/generating-and-using-tokens/#generating-a-token)
   2) Verify the user record with the API

    ```sh
    # note that the colon after the token is required in curl 
    curl -u <token>: 'https://sonarqube.qa.k8s.psu.edu/api/users/search?q=<username>'
    ```
   3) Run the following `curl` command, replacing the needed values, to update the user record to use SAML. 
    ```sh
    # note that the colon after the token is required in curl 
    curl -u <token>: --data "login=<username>&newExternalIdentity=<email address>&newExternalProvider=saml" https://sonarqube.qa.k8s.psu.edu/api/users/update_identity_provider
    ```
3) If they are not in the UMGs `infra-ai-app-platforms-k8s` or `software_eng`, they will need to be added as user for the `s8-sonarqube-qa` application in MS Azure/Entra.

## Components

SonarQube also uses Dependency Checker.  [See here for documentation about this plugin and how to upgrade it.](https://git.psu.edu/swe-admin/swe-site/-/wikis/DependencyChecker)

## Dependencies
**TODO:** What services are dependent on this operator/services or what does this service depend on.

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
**TODO:** How to upgrade the operator/service

## Tasks
**TODO:** Other tasks that we periodically do for the operator/service.

## Troubleshooting
**TODO:** List common errors and how to troubleshoot them.

## Test Plan
**TODO:** How to test the operator/service when a change is made to ensure it is working.
