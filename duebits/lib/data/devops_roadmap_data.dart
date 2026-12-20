import '../models/roadmap_models.dart';

final List<Phase> devopsRoadmapData = [
  Phase(
    id: 'd-phase-1',
    number: 'Phase I',
    headline: 'Linux, Git & Networking Basics',
    byline: '// Week 1 · Linux · Bash · Git · Networking Basics',
    weeks: [
      Week(
        id: 'd-w1',
        icon: '🐧',
        title: 'Week 1 — Linux, Git & Networking',
        desc: 'The absolute foundation — zero DevOps without these. Learn file systems, scripting, version control, and web routing.',
        badge: 'Foundation 🐧',
        defaultOpen: true,
        sections: [
          TaskSection(
            heading: 'Day 1–2 — Linux Fundamentals',
            tasks: [
              RoadmapTask(
                id: 'd-t1',
                title: 'Linux file system, permissions, and command line tools',
                desc: 'Practice core commands (ls, cd, grep, chmod, chown, ps, top, kill, df) on WSL or Ubuntu VM. Understand user groups and read/write/execute permissions.',
                tag: 'LINUX',
                tagClass: 't-devops-concept',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 3 — Shell Scripting',
            tasks: [
              RoadmapTask(
                id: 'd-t2',
                title: 'Write basic Bash shell scripts to automate tasks',
                desc: 'Write 3 basic scripts: automate a directory backup, check disk usage threshold and send warning, and verify server connection using ping tests.',
                tag: 'BASH',
                tagClass: 't-devops-tool',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 4–5 — Git & GitHub Version Control',
            tasks: [
              RoadmapTask(
                id: 'd-t3',
                title: 'Master advanced Git workflow and repository management',
                desc: 'Practise git init, clone, add, commit, push, pull, branch, merge, rebase, and resolving merge conflicts. Set up a public GitHub profile with pinned repositories.',
                tag: 'GIT',
                tagClass: 't-devops-tool',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 6 — Networking Foundations',
            tasks: [
              RoadmapTask(
                id: 'd-t4',
                title: 'Understand IP, DNS, ports, TCP/UDP, and HTTP/HTTPS',
                desc: 'Be able to explain what happens when you type a URL into a browser. Understand how traffic routing, ports, and protocols secure the web.',
                tag: 'NETWORKING',
                tagClass: 't-devops-concept',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 7 — Practical Revision',
            tasks: [
              RoadmapTask(
                id: 'd-t5',
                title: 'Revise command lines and test Git flows',
                desc: 'Write 10 common Linux commands with explanations. Practice an end-to-end Git feature-branch-and-merge flow.',
                tag: 'REVISION',
                tagClass: 't-devops-interview',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'd-phase-2',
    number: 'Phase II',
    headline: 'Docker & CI/CD Pipelines',
    byline: '// Week 2 · Containers · Docker Compose · GitHub Actions CI/CD',
    weeks: [
      Week(
        id: 'd-w2',
        icon: '🐳',
        title: 'Week 2 — Docker & CI/CD Pipelines',
        desc: 'Containers and automated pipelines are the #1 most asked topics in fresher DevOps JDs. Learn to package and test code automatically.',
        badge: 'Most Asked 🔥',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Day 1–2 — Docker Containers',
            tasks: [
              RoadmapTask(
                id: 'd-t6',
                title: 'Understand containerization, Docker architecture, and commands',
                desc: 'Learn Container vs VM. Master Dockerfiles, building images, running containers, mapping ports, and checking logs using docker ps and docker run.',
                tag: 'DOCKER',
                tagClass: 't-devops-concept',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 3 — Multi-Container Compose',
            tasks: [
              RoadmapTask(
                id: 'd-t7',
                title: 'Setup multi-container environments using Docker Compose',
                desc: 'Learn volumes, custom bridge networks, and write a docker-compose.yml to run your backend application connected to a live database (e.g., MySQL/PostgreSQL).',
                tag: 'DOCKER',
                tagClass: 't-devops-tool',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 4–5 — CI/CD & GitHub Actions',
            tasks: [
              RoadmapTask(
                id: 'd-t8',
                title: 'Build continuous integration pipelines with GitHub Actions',
                desc: 'Understand continuous integration vs deployment. Write a YAML workflow triggered on git push to run unit tests, compile code, and build a Docker image.',
                tag: 'CI/CD',
                tagClass: 't-devops-tool',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 6 — Mini Project 1',
            tasks: [
              RoadmapTask(
                id: 'd-t9',
                title: 'Dockerize and integrate CI/CD for your backend app',
                desc: 'Create a Dockerfile and docker-compose setup for your existing Spring Boot or Node.js project. Add a GitHub Actions pipeline that builds and tests on every push.',
                tag: 'PROJECT',
                tagClass: 't-devops-project',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 7 — Docker Interview Prep',
            tasks: [
              RoadmapTask(
                id: 'd-t10',
                title: 'Practice core Docker and CI/CD interview questions',
                desc: 'Be ready to answer: "Dockerfile vs Image vs Container?", "CMD vs ENTRYPOINT?", "What is docker-compose?", "Explain CI/CD benefits."',
                tag: 'INTERVIEW',
                tagClass: 't-devops-interview',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'd-phase-3',
    number: 'Phase III',
    headline: 'AWS Cloud & Kubernetes Basics',
    byline: '// Week 3 · EC2 · S3 · IAM · VPC · Kubernetes Orchestration',
    weeks: [
      Week(
        id: 'd-w3',
        icon: '☁️',
        title: 'Week 3 — AWS Cloud & Kubernetes',
        desc: 'Deploy apps to the cloud and orchestrate them. AWS is the #1 cloud filter for fresher DevOps roles.',
        badge: 'Cloud & K8s ☁️',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Day 1–2 — AWS Core Services',
            tasks: [
              RoadmapTask(
                id: 'd-t11',
                title: 'Set up an AWS Free Tier account and explore core services',
                desc: 'Understand EC2 (compute), S3 (storage), IAM (security & access control), and VPC (virtual networks). Learn about Regions and Availability Zones.',
                tag: 'AWS',
                tagClass: 't-devops-concept',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 3 — Cloud Deployment',
            tasks: [
              RoadmapTask(
                id: 'd-t12',
                title: 'Deploy your dockerized application onto an AWS EC2 instance',
                desc: 'Launch a t2.micro EC2 instance, SSH into it, install Docker, pull your application image from DockerHub, and run the container live.',
                tag: 'AWS',
                tagClass: 't-devops-tool',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 4–5 — Kubernetes Concepts',
            tasks: [
              RoadmapTask(
                id: 'd-t13',
                title: 'Understand container orchestration with Kubernetes (K8s)',
                desc: 'Learn K8s architecture: Pods, Deployments, Services, and Nodes. Install minikube or Kind locally and practice deploying a basic pod.',
                tag: 'KUBERNETES',
                tagClass: 't-devops-concept',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 6 — Mini Project 2',
            tasks: [
              RoadmapTask(
                id: 'd-t14',
                title: 'Build an automated deployment pipeline to AWS EC2',
                desc: 'Create an automated pipeline: git push → GitHub Actions builds Docker image → pushes to DockerHub → triggers SSH deploy on EC2 to run the new container.',
                tag: 'PROJECT',
                tagClass: 't-devops-project',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 7 — Cloud & K8s Prep',
            tasks: [
              RoadmapTask(
                id: 'd-t15',
                title: 'Practice AWS and Kubernetes interview questions',
                desc: 'Be ready to answer: "What is IAM and S3?", "Why choose Kubernetes over Docker Compose?", "What is a Pod vs Deployment in K8s?"',
                tag: 'INTERVIEW',
                tagClass: 't-devops-interview',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
  Phase(
    id: 'd-phase-4',
    number: 'Phase IV',
    headline: 'Monitoring, IaC & Interview Blitz',
    byline: '// Week 4 · Prometheus · Grafana · Terraform · Resume & LinkedIn',
    weeks: [
      Week(
        id: 'd-w4',
        icon: '📊',
        title: 'Week 4 — Monitoring, IaC & Job Prep',
        desc: 'Add visibility to your systems with monitoring, manage infra with code, and refine your resume for recruitment.',
        badge: 'Job Ready 🎯',
        defaultOpen: false,
        sections: [
          TaskSection(
            heading: 'Day 1–2 — Observability & Monitoring',
            tasks: [
              RoadmapTask(
                id: 'd-t16',
                title: 'Set up Prometheus and Grafana for metrics and dashboards',
                desc: 'Understand metrics vs logs vs traces. Run Prometheus and Grafana containerized via docker-compose and build a dashboard to monitor your app CPU/memory usage.',
                tag: 'MONITORING',
                tagClass: 't-devops-concept',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 3 — Infrastructure as Code (IaC)',
            tasks: [
              RoadmapTask(
                id: 'd-t17',
                title: 'Learn Terraform basics to provision cloud resources',
                desc: 'Understand why IaC is useful. Learn HashiCorp Configuration Language (HCL) syntax and write a simple Terraform script to create an AWS S3 bucket.',
                tag: 'TERRAFORM',
                tagClass: 't-devops-tool',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 4 — Resume Update',
            tasks: [
              RoadmapTask(
                id: 'd-t18',
                title: 'Update your resume to feature your new DevOps skill sets',
                desc: 'Add a DevOps skills section: Linux, Bash, Git/GitHub, Docker, GitHub Actions, AWS (EC2, S3, IAM), Kubernetes (basics), Prometheus, Grafana, Terraform. Detail your two mini-projects.',
                tag: 'RESUME',
                tagClass: 't-devops-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 5–6 — Interview Blitz',
            tasks: [
              RoadmapTask(
                id: 'd-t19',
                title: 'Practice mock interviews and run through 50 DevOps questions',
                desc: 'Record yourself explaining: SDLC, continuous integration/deployment, docker network types, pod lifecycles, AWS VPC concepts, monitoring metrics, and Terraform state files.',
                tag: 'INTERVIEW',
                tagClass: 't-devops-interview',
              ),
            ],
          ),
          TaskSection(
            heading: 'Day 7 — LinkedIn & Final Polish',
            tasks: [
              RoadmapTask(
                id: 'd-t20',
                title: 'Optimize your LinkedIn profile and clean GitHub repositories',
                desc: 'Add DevOps skills, post project walkthroughs, write a clear README for your projects, and set your profile status to looking for internships.',
                tag: 'FINAL POLISH',
                tagClass: 't-devops-interview',
              ),
            ],
          ),
        ],
      ),
    ],
  ),
];
