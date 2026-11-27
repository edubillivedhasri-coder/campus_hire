# CampusHire — Student Placement and Recruitment Management System

CampusHire is a monolithic Spring Boot and Thymeleaf placement portal. It keeps student profiles, job listings, applications, and placement decisions in an H2 database.

## Features

- Student self-registration with backend validation and BCrypt password hashing.
- Student profile editing, opportunity browsing, eligibility checks, duplicate application prevention, and application history.
- Admin (Placement Officer) dashboard with student/job/application/decision counts, job create/edit/delete, student profiles, and application status updates (Pending, Shortlisted, Rejected, Selected).
- Role restrictions: registration always creates a STUDENT; admin accounts are bootstrapped from environment variables and can never be self-selected. Passwords use BCrypt.
- H2 persistence for local use, responsive Thymeleaf pages, health/readiness endpoints, and container/Kubernetes examples.
- Five fictional placement listings are inserted into H2 on startup when missing, without duplicating them on later starts.

## Prerequisites

- JDK 21 and Maven 3.6.3 or later.
- Docker Engine/Desktop only for image commands.
- Jenkins with Pipeline, Git, Credentials Binding, and JUnit plugins; a Jenkins agent with JDK 21, Maven, Docker CLI/daemon access, and optionally `kubectl` plus `envsubst`/Kubernetes credentials.
- A Kubernetes cluster and `kubectl` only for the deployment section.

Spring Boot 4.0.9 is configured and requires Java 17 or later; this project targets Java 21. See the official [Spring Boot system requirements](https://docs.spring.io/spring-boot/4.0/system-requirements.html).

## Run locally

From the `campushire` project directory:

```bash
mvn test
mvn spring-boot:run
```

Open <http://localhost:8080>. The local H2 file database is created in `data/campushire.mv.db`; it persists between local restarts. The H2 console is disabled. The health endpoint is <http://localhost:8080/actuator/health>.

The first startup adds these fictional demonstration listings to the same H2 database used by the student and admin dashboards: Software Engineer (Northstar Technologies, 12 LPA), Java Developer (BlueOrbit Systems, 9.5 LPA), Graduate Engineer Trainee (Meridian Engineering, 6 LPA), Data Analyst (InsightWorks Analytics, 8 LPA), and Cloud Engineer (SkyGrid Cloud Services, 11 LPA). Each listing includes a minimum CGPA and eligibility text. The startup initializer checks the role and company before inserting, so restarts do not create duplicate sample listings.

### Create a demo administrator

There is no shared or hardcoded demo password. Public registration always assigns the `STUDENT` role. To create an administrator, stop the running app, set a unique admin email and a random password in the same PowerShell window, then start the app there. The startup bootstrap hashes the password and creates the account only if that email is not already registered; it never promotes or resets an existing account.

There are no built-in admin credentials. The commands below generate the one-time password and print the email and password to that terminal. Use those values at `/admin/login`. If you already have an admin account for that email, the bootstrap deliberately will not change its password; use that existing password or choose a new, unused email for a separate demo account.

```bash
# PowerShell: use an email not already present in this H2 database.
$env:CAMPUSHIRE_ADMIN_EMAIL = 'placement.admin@demo.example.edu'
$demoPasswordBytes = New-Object byte[] 24
$demoPasswordRng = [Security.Cryptography.RandomNumberGenerator]::Create()
$demoPasswordRng.GetBytes($demoPasswordBytes)
$demoPasswordRng.Dispose()
$env:CAMPUSHIRE_ADMIN_PASSWORD = [Convert]::ToBase64String($demoPasswordBytes)
Write-Host "Demo admin email: $env:CAMPUSHIRE_ADMIN_EMAIL"
Write-Host "One-time demo password: $env:CAMPUSHIRE_ADMIN_PASSWORD"
mvn spring-boot:run
```

Sign in at <http://localhost:8080/admin/login> with the displayed email and generated password. Successful admin sign-in opens `/admin`, where **Manage Jobs** creates, edits, and deletes listings, **Students** shows profiles, and **Applications** supports status changes. To protect the credential, keep it out of source control and clear the environment variables after stopping the app with `Remove-Item Env:CAMPUSHIRE_ADMIN_PASSWORD, Env:CAMPUSHIRE_ADMIN_EMAIL`; close the terminal to discard the displayed password.

To change an existing admin email and password, sign in and open **Account Settings** from the admin dashboard. Enter the current password, the new email, and a new password twice. The app verifies the current password, enforces a unique email and a password of 12–72 characters, saves the new credentials with BCrypt, and signs you out. Sign back in at `/admin/login` using the new email and password. Startup environment variables will not overwrite this account.

Students use `/login` and can create an account at `/register`; public registration always grants `STUDENT` and cannot create or grant admin privileges. If the chosen email already belongs to any account, choose another email rather than attempting to promote it. Existing administrator credentials are not reset by the bootstrap. Existing local `OFFICER` role records are converted to `ADMIN` when the app starts.

## Architecture

`Student`, `Job`, and `JobApplication` are JPA entities. Repositories provide persistence, `PortalService` contains registration/application and eligibility rules, `SecurityConfig` protects admin/student routes, and `HomeController` serves the Thymeleaf portal. Local configuration uses H2 file storage; Kubernetes overrides it with an in-memory H2 database.

## GitHub setup

The project folder may not yet have a GitHub remote. Create an empty repository on GitHub, then from this directory:

```bash
git init -b main
git add .
git commit -m "Build CampusHire placement portal"
git remote add origin https://github.com/YOUR-ACCOUNT/YOUR-REPOSITORY.git
git push -u origin main
```

Replace the remote URL with your repository. Do not add database files, `.env` files, passwords, or kubeconfig files. Configure the Jenkins job to use this GitHub repository after pushing.

## Demonstration walkthrough

1. Restart the application if it was already running before sample seeding was added, then visit the homepage. The five sample openings are also visible at `/jobs`.
2. **Student demo:** Register a student with a branch, CGPA, graduation year, and skills, then sign in.
3. Review the profile and open jobs. Attempt an ineligible or duplicate application to see the backend validation feedback; apply for an eligible job and check its Pending status in application history.
4. **Admin demo:** Sign out and sign in at `/admin/login` with the administrator email and generated password from the demo admin setup above.
5. Add a job with salary, description, eligibility criteria, future application deadline, minimum CGPA, and optional comma-separated eligible branches; edit it and confirm it appears on the student dashboard.
6. Review student profiles and applications, then update an application status to Shortlisted, Rejected, or Selected. Students can view this state but cannot update it or access admin pages.
7. Sign back in as the student and confirm the new status appears in history. Try `/admin` and an admin status endpoint as a student; server-side authorization must deny both.

## Docker

Check Docker availability with `docker version`. Build and run:

```bash
docker build -t campushire:local .
docker run --rm -p 8080:8080 \
  --mount type=bind,source="${PWD}/data",target=/app/data \
  -e SPRING_DATASOURCE_URL='jdbc:h2:file:/app/data/campushire;DB_CLOSE_ON_EXIT=FALSE' \
  -e CAMPUSHIRE_ADMIN_EMAIL=officer@example.edu \
  -e CAMPUSHIRE_ADMIN_PASSWORD='replace-with-a-strong-password' \
  campushire:local
```

Run this from the project directory (the directory containing `data`). The bind mount shares the existing `data` directory with the container, and the URL makes H2 open `/app/data/campushire.mv.db`. Thus local Spring Boot runs continue to use the unchanged `./data/campushire` default, while Docker uses that same database file through the mount. Stop the local app before starting the container, and do not run both against the same H2 file at once. Keep the mount in place on every run; without it, container data is ephemeral. On Windows PowerShell, `${PWD}` resolves to the current project directory and can be used in the same command.

Before changing database configuration or running an image against the existing file, make a backup while the application is stopped. For example, from the project directory in PowerShell:

```powershell
Copy-Item -LiteralPath .\data\campushire.mv.db -Destination .\data\campushire.mv.db.backup
```

Store a dated backup outside the mounted `data` directory for longer-term safekeeping. Never copy an actively used H2 file as a backup; stop the application first. Do not remove or replace `campushire.mv.db` when building or running the image. Image name and tag are supplied as the image reference (`<name>:<tag>`), for example `docker build -t your-registry/campushire:v1 .`. The container runs as a non-root user; ensure the mounted directory is writable by Docker so H2 can update its files. This single-container setup is for demonstration.

## Jenkins CI/CD

1. Push this repository to GitHub and create a Jenkins Pipeline job configured to use its `Jenkinsfile` (GitHub webhook or polling can trigger builds).
2. Install Jenkins Pipeline, Git, Credentials Binding, and JUnit plugins. Provide a Maven 3.9+ and JDK 21 toolchain on the build agent. The agent needs Docker daemon access; enable Docker access only for trusted agents/builds.
3. Add Jenkins username/password credential ID `dockerhub-creds` for the target image registry. Use a registry token as the password.
4. For cluster deployment, add a Jenkins secret file credential ID `campus-kubeconfig` whose context can deploy to the intended namespace. Install compatible `kubectl` on that agent and grant only the deployment permissions it needs.
5. Run with `PUBLISH_IMAGE` enabled to push, and `DEPLOY_K8S` enabled to apply the manifests and roll out the selected image. Set `IMAGE_NAME`, optional `IMAGE_TAG`, and `K8S_NAMESPACE` parameters. Image tag defaults to the Jenkins build number.

The pipeline runs `mvn clean verify`, builds the Docker image, optionally pushes it, and optionally applies Kubernetes config and waits for rollout. It publishes JUnit reports and archives the JAR. Deploying requires an existing namespace and a usable cluster context in the supplied kubeconfig.

## Kubernetes

Check cluster access first with `kubectl cluster-info` and `kubectl get nodes`. Build/push an image accessible to the cluster, then:

```bash
kubectl create namespace campushire
kubectl create secret generic campushire-admin -n campushire \
  --from-literal=email='officer@example.edu' \
  --from-literal=password='replace-with-a-strong-password'
kubectl apply -n campushire -f k8s/configmap.yaml
kubectl apply -n campushire -f k8s/service.yaml
kubectl apply -n campushire -f k8s/deployment.yaml
kubectl set image deployment/campushire campushire=your-registry/campushire:your-tag -n campushire
kubectl rollout status deployment/campushire -n campushire
kubectl port-forward service/campushire 8080:8080 -n campushire
```

The sample deployment uses one replica because H2 in-memory state is not shared between pods. Readiness and liveness probes use Spring Boot Actuator. The sample ConfigMap uses H2 in-memory mode: all application data is lost on pod restart/replacement and must not be treated as durable. For a real multi-replica installation, replace H2 with managed PostgreSQL (or another supported shared database), provide credentials through a Kubernetes Secret, and use durable backups. Do not store secrets in the ConfigMap or Git. For private registries, configure an image pull secret in the namespace and reference it in the Deployment.

## Notes

- H2 is appropriate for a college demonstration, not a production multi-user deployment.
- Changing status and job administration are `ADMIN`-only actions. Student registration cannot grant admin role.
- The app uses schema auto-update for a simple demo. Production systems should use managed schema migrations and stronger operational controls.



