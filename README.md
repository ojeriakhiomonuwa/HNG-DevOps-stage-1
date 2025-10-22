# Automated Docker Deployment Script

This project contains a Bash script named deploy.sh that automates the setup, deployment, and configuration of a Dockerized application on a remote Linux server. The script handles every stage of deployment, from cloning a repository to configuring Nginx as a reverse proxy, with proper validation, error handling, and logging.

## Project Overview

The goal of this project is to demonstrate automation and reliability in DevOps practices by creating a production-grade Bash script that performs deployment tasks end-to-end without external configuration management tools such as Ansible or Terraform.

## Features

Collects and validates required parameters such as:

* Git repository URL

* Personal Access Token (PAT)

* Branch name (defaults to main if not provided)

* SSH details of the remote server (username, IP address, SSH key path)

* Application internal port

* Authenticates and clones or updates the repository

* Establishes SSH connection with the remote server

* Installs and configures Docker, Docker Compose, and Nginx

* Builds and deploys Docker containers

* Configures Nginx as a reverse proxy to forward traffic to the container

* Validates successful deployment and service availability

* Implements structured logging and error handling

* Supports idempotent re-runs and optional cleanup operations

## Prerequisites

### Before running the script, ensure the following:

* You have a remote Linux server with SSH access.

* Docker and Nginx are not already running conflicting configurations.

* You have a valid GitHub Personal Access Token (PAT) with permission to clone repositories.

* You have Bash installed on your local system.