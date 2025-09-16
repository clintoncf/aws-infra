### **Creating OIDC (OpenID Connect) Integration between GitHub and AWS**

This guide will walk you through the steps to set up [OpenID Connect (OIDC) between GitHub and AWS](https://docs.github.com/en/actions/security-for-github-actions/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services), enabling secure, token-based authentication to your AWS resources from GitHub Actions. This is part of the broader trend of using OIDC to avoid managing long-term AWS credentials (i.e., Access Keys and Secret Keys) within GitHub Actions.

### **Overview**

With OIDC, GitHub Actions can authenticate directly with AWS using an identity provider (IdP) set up in AWS. This eliminates the need to store AWS access keys in GitHub and enhances security by leveraging temporary, short-lived credentials.

### **Prerequisites**
1. **GitHub Organization/Repository**: You need access to the GitHub repository where the action will run.
2. **AWS Account**: You need access to the AWS account to configure the IAM roles and OIDC settings.
3. **GitHub Actions**: Your project should be using GitHub Actions to automate workflows.

### **Step 1: Configure OIDC in AWS**

1. **Sign in to AWS Console**:
   - Go to the **IAM** (Identity and Access Management) console.

2. **Create an OIDC Identity Provider**:
   - In the IAM console, navigate to **Identity providers** under the **Access management** section.
   - Click on **Add provider**.
   - For **Provider Type**, select **OIDC**.
   - For the **Provider URL**, enter:
     ```
     https://token.actions.githubusercontent.com
     ```
   - Choose **GitHub** as the audience type.
   - Enter the following URL format for the audience field (replace `your-org` with your GitHub organization  `ZSoftly`):
     ```
    For the "Audience": Use sts.amazonaws.com
     ```
   - Click **Next** and then **Add provider**.

3. **Create an IAM Role for GitHub Actions**:
   - Go to **Roles** in the IAM console and click **Create role**.
   - Select **Web Identity** as the trusted entity type.
   - Choose the **OIDC provider** you just created (e.g., `GitHub`).
   - For the **Audience**, use the value `sts.amazonaws.com` (which is the default).
   - In the **Select Role Permissions** section, attach the appropriate permissions (e.g., `AmazonS3FullAccess`, `AWSLambda_FullAccess`, or your own custom policies).
   - Under **Trust relationships**, ensure that the trust policy allows GitHub’s OIDC provider.

   Here's an example trust policy that allows access to all repositories in a specific GitHub organization:

   ```json
   {
     "Version": "2012-10-17",
     "Statement": [
       {
         "Effect": "Allow",
         "Principal": {
           "Federated": "arn:aws:iam::<AWS_ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com"
         },
         "Action": "sts:AssumeRoleWithWebIdentity",
         "Condition": {
           "StringEquals": {
             "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
             "token.actions.githubusercontent.com:sub": "repo:ZSoftly/aws-infra:ref:refs/heads/*"
           }
         }
       }
     ]
   }
   ```
- Name the role with the format `zsoftly-${projectname}-${environment}-oidc-role`

4. **Get the Role ARN**:
   - After creating the role, note the **Role ARN** because you'll use it in your GitHub Actions workflow.

### **Step 2: Set Up GitHub Actions**

1. **Create a GitHub Action Workflow**:
   - Inside your repository, create a `.github/workflows/` directory if it doesn’t exist.
   - Add a new YAML file (e.g., `aws-oidc.yml`) inside this directory.

2. **Example GitHub Actions Workflow**:
   Here’s an example of how to use the OIDC-based authentication to access AWS resources like S3.

```yaml
name: AWS OIDC Authentication

on:
  push:
    branches:
      - main

jobs:
  aws-auth:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v2

      - name: Set up AWS credentials with OIDC
        uses: aws-actions/configure-aws-credentials@v1
        with:
          role-to-assume: arn:aws:iam::<AWS_ACCOUNT_ID>:role/<ROLE_NAME>
          aws-region: us-east-1

      - name: List S3 Buckets
        run: |
          aws s3 ls
```

3. **Explanation**:
   - `aws-actions/configure-aws-credentials`: This action configures AWS credentials for subsequent AWS CLI commands.
   - `role-to-assume`: This is the IAM Role ARN you created in Step 1.
   - `aws-region`: The AWS region in which your resources (like S3 buckets) are located.

4. **Add Permissions for GitHub Actions to Assume the Role**:
   - Ensure that the IAM role you created in AWS trusts the GitHub OIDC provider.
   - The OIDC token request will be automatically handled by the `configure-aws-credentials` GitHub Action, using the role ARN provided.

### **Step 3: Test Your Setup**

To verify that the OIDC integration is working, push a change to the repository’s `main` branch (or the branch configured in the workflow). GitHub Actions will execute the workflow, and the AWS CLI command (`aws s3 ls`) should return a list of S3 buckets from your AWS account.

#### Troubleshooting
If you encounter issues, check the following:
- Ensure the GitHub repository is correctly linked to the AWS IAM role using the correct audience and subject in the trust policy.
- Confirm that the role in AWS has the correct permissions (e.g., `AmazonS3FullAccess` for interacting with S3).
- Inspect the logs in GitHub Actions to ensure that the `aws-actions/configure-aws-credentials` step successfully assumes the role.

### **Security Best Practices**
- **Principle of Least Privilege**: Only grant the minimum permissions necessary to perform the task.
- **Role-based Access Control (RBAC)**: If your GitHub repository is part of an organization, use specific repository names or organizations in the OIDC condition (`token.actions.githubusercontent.com:sub`).
- **Use MFA**: Where possible, enforce MFA in AWS for additional security.

### **Conclusion**

By integrating GitHub Actions with AWS using OIDC, you avoid the need to manage long-lived AWS access keys, making your automation processes more secure and easier to manage. This solution is scalable, as it uses GitHub’s secure OIDC authentication, and you can apply it across multiple workflows with different AWS permissions.

This setup also reduces the overhead of rotating access keys, as it uses temporary security credentials that automatically expire after a short duration, further improving the security posture.
