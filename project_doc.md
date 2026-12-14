<picture><source media="(prefers-color-scheme: dark)" srcset="https://nextwork.ai/static/nextwork-logo-paper.svg" /><img src="https://nextwork.ai/static/nextwork-logo-leather.svg" alt="NextWork" width="300" /></picture>

# AWS Three-Tier App with Terraform

**Project Link:** [View Project](https://nextwork.ai/projects/756c1b99-7e65-446c-8141-0f42ba0b63d1)

---

![](https://nextwork.ai/juanmhdez/uploads/756c1b99-7e65-446c-8141-0f42ba0b63d1_ldd55u2h)

## Project Overview: Why Three-Tier Architecture Matters

### Goals and motivation

In this project, I'm building a three-tier AWS network in Terraform. It has a VPC with public application and databese subnets across two Availability Zones. An Application Load Balancer sends traffic to Auto Scaling EC2 instances in private subnets. Those instances run a PHP app backed by an isolated RDS MySQL database.

This matters because separating tiers with chained security groups keeps the database off the internet, as in real production systems. Writing it as code also makes it repeatable and easy to tear down.

## Building the VPC and Subnet Architecture

### Setting up the foundation

In this step, I'm setting up a Terraform project with main.tf that defines a VPC and six subnets across two Availability Zones. I'm also adding variables.tf, terraform.tfvars and output.tf for inputs, values, and outputs. Then I will run terraform init, plan and apply to deploy in to AWS.

I'm doing this so that I can have the network foundation for all three tiers (public, application and database) in place before adding routing, security groups and the app.

![Building the VPC and Subnet Architecture](https://nextwork.ai/juanmhdez/uploads/756c1b99-7e65-446c-8141-0f42ba0b63d1_3pz9p02e)

### The purpose of tier isolation across Availability Zones

Splitting into tiers provides isolation and layered security. Only the load balancer is public, the app servers sit in private subnets and the database has no internet route at all. Chained security groups limit each tier to talking with its neighbor. Using two AZs means the app stays available if one data center fails, because the ALB, Auto Scaling Group and subnets span both zones.

## Configuring Routing and Security Group Chaining

### Routing traffic through the tiers

In this step, I'm configuring an Internet Gateway, a NAT Gateway, route tables and three chained security groups so that traffic can flow only where it should. Public subnets route to the internet through the IGW and private app subnets reach out through the NAT. The database subnets stay local-only. The security groups allow internet to ALB, ALB to app, and app to database.

![Configuring Routing and Security Group Chaining](https://nextwork.ai/juanmhdez/uploads/756c1b99-7e65-446c-8141-0f42ba0b63d1_sn3l7uot)

### How chaining enforces tier boundaries

The chaining pattern works by having each security group allow traffic only from the group of the tier above it, not from IP ranges. The ALB group accepts intenet traffic on port 80. The app group accepts port 80 only from the ALB group. The database security group only allows port 3306 from the app group, so the internet has no path to the database.

## Deploying the RDS Database in Isolated Subnets

### Provisioning the database tier

In this step, I'm setting up a DB subnet group that places the database in my isolated subnets. I'm also deploying a private RDS MySQL instance with no public access, so that I can keep the data tier unreachable from the internet. Only the app tier security group can connect to it on port 3306, which I verify after deploying.

![Deploying the RDS Database in Isolated Subnets](https://nextwork.ai/juanmhdez/uploads/756c1b99-7e65-446c-8141-0f42ba0b63d1_uc2glz5y)

### Security group configuration for the database

The security group attached is the database security group, the third in the chain. Its inbound rule allows port 3306 (MySQL) from the app tier security group, referenced by security group ID, not by an IP range. Only instances in the app tier can reach the database. This is the same rule I confirmed after deploying.

## Launching the Load Balancer, Auto Scaling Group, and PHP Frontend

### Wiring together the public and application tiers

In this step, I'm deploying an Application Load Balancer with a target group and HTTP listener, plus a launch template and Auto Scaling Group. The launch template runs a PHP app that connects to RDS and the group spreads instances across both app subnets. This is so that traffic can flow from the internet through the ALB to healthy app servers, which then read and write to the database.

### Proving load balancing across instances

When I refresh I see the instance ID and Availability Zone shown on the PHP dashboard switch between the two EC2 instances. This proves that the ALB is spreading requests across healthy instancesin both app subnets, not sending everything to one server. It also shows that the Auto Scaling Group's instances are registered and passing health checks in the target group.

## Adding CloudWatch Monitoring and Alerting

![Adding CloudWatch Monitoring and Alerting](https://nextwork.ai/juanmhdez/uploads/756c1b99-7e65-446c-8141-0f42ba0b63d1_gq286h6z)

### What the alarms monitor and why it matters

In this project extension, the CPU high alarm triggers when average ASG CPU stays at or above 80% for 4 minuts (2 periods of 120 seconds). It emails me through SNS and runs the scale-out policy, which add 1 instance. The CPU low alarm triggers at or below 30% for 4 minutes and runs the scale-in policy, which removes 1 insyance. Both policies use a 300-second cooldown. The healthy hosts alarm notifies me through SNS within 1 minute when the ALB target group has fewer that 2 healthy hosts. That alarm only alets me and doesn't change capacity.

## Reflections and Takeaways

### Key tools and concepts learned

The key tools I used include Terraform, VPC, an Internet Gateway and NAT Gateway, security groupsm RDS MySQL, an Application Load Balancer, EC2 launch templates and Auto Scaling Groups, plus CloudWatch alarms and SNS. Key concepts I learnt include three-tier architecture, security group chainig, and isolaed database subnets.

### Time and challenges

This project took me approximately 2 hours. The most challenging part was setting up the connectivity.

### Looking ahead

I did this project today to learn how to build a secure, highly available three-tier network on AWS using Terraform. That covers a VPC, load balancer, Auto Scaling, and private RDS database. Another skill I want to learn is implemento CI/CD with AWS.
