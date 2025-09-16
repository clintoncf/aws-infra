# GitHub Pages Custom Domain Configuration

This Terraform configuration sets up a custom domain (`docs.zsoftly.com`) for the ZSoftly GitHub Pages documentation site.

## Purpose

This configuration was implemented to:

1. Provide a professional, branded URL for our documentation site
2. Improve user experience by having a consistent domain namespace
3. Enable direct DNS resolution for our GitHub Pages site

## Multi-Domain Context

**Note:** ZSoftly maintains two domains in Cloudflare:
- zsoftly.com
- zsoftly.ca

This configuration currently supports only the **zsoftly.com** domain. The parameter names and variables are specifically named with `_zsoftly_com` to allow for future expansion to support zsoftly.ca.

## How It Works

The Terraform configuration creates a DNS record in Cloudflare to point a custom subdomain to our GitHub Pages site:

- A `CNAME` record pointing `docs.zsoftly.com` to `zsoftly.github.io` (with proxy disabled)

## Prerequisites

### AWS Authentication

- You must be authenticated to AWS with credentials that have access to the S3 bucket used for storing Terraform state.
- Authentication methods include:
  - AWS CLI credentials (`~/.aws/credentials`)
  - Environment variables (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`)
  - IAM roles (when running on AWS infrastructure)
  - AWS SSO authentication

The Terraform state is stored in the following S3 bucket:
```terraform
terraform {
  backend "s3" {
    bucket = "zsoftly-poc-sandbox-terraform-cac1"
    key    = "aws/terraform/05_cloudflare/github"
    region = "ca-central-1"
  }
}
```

### Cloudflare Credentials

#### Option 1: AWS Parameter Store (Recommended)

This Terraform configuration is set up to automatically fetch Cloudflare credentials from AWS Parameter Store, using domain-specific parameter paths.

**One-time Setup:**

Store your Cloudflare Zone ID and API Token in AWS Parameter Store:

```bash
# Store your Cloudflare Zone ID for zsoftly.com
aws ssm put-parameter \
    --name "/zsoftly/cloudflare/zsoftly_com/zone_id" \
    --type "SecureString" \
    --value "your_zsoftly_com_zone_id_value" \
    --description "Cloudflare Zone ID for zsoftly.com" \
    --tags "Key=Project,Value=ZSoftly" "Key=Environment,Value=Production" "Key=Domain,Value=zsoftly.com" \
    --region ca-central-1

# Store your Cloudflare API Token for zsoftly.com, its intentional, how the value is passd like that
aws ssm put-parameter \
    --name "/zsoftly/cloudflare/zsoftly_com/api_token" \
    --type "SecureString" \
    --value="your_api_token_value" \
    --description "Cloudflare API Token for zsoftly.com DNS management" \
    --tags "Key=Project,Value=ZSoftly" "Key=Environment,Value=Production" "Key=Domain,Value=zsoftly.com" \
    --region ca-central-1
```

**Verification:**

You can verify the parameters were stored correctly (but not see their values) with:

```bash
aws ssm describe-parameters \
    --parameter-filters "Key=Name,Values=/zsoftly/cloudflare/zsoftly_com/zone_id,/zsoftly/cloudflare/zsoftly_com/api_token" \
    --region ca-central-1
```

**Future Extension for zsoftly.ca:**

When ready to extend this configuration to support zsoftly.ca, follow these steps:

1. Store the zsoftly.ca credentials in AWS Parameter Store:
   ```bash
   aws ssm put-parameter \
       --name "/zsoftly/cloudflare/zsoftly_ca/zone_id" \
       --type "SecureString" \
       --value "your_zsoftly_ca_zone_id_value" \
       --description "Cloudflare Zone ID for zsoftly.ca" \
       --tags "Key=Project,Value=ZSoftly" "Key=Environment,Value=Production" "Key=Domain,Value=zsoftly.ca" \
       --region ca-central-1

   aws ssm put-parameter \
       --name "/zsoftly/cloudflare/zsoftly_ca/api_token" \
       --type "SecureString" \
       --value"your_api_token_value" \
       --description "Cloudflare API Token for zsoftly.ca DNS management" \
       --tags "Key=Project,Value=ZSoftly" "Key=Environment,Value=Production" "Key=Domain,Value=zsoftly.ca" \
       --region ca-central-1
   ```

2. Create additional variables in variables.tf for zsoftly.ca
3. Create a separate module call in main.tf for the zsoftly.ca domain

When running Terraform, ensure you have AWS credentials that can access these parameters.

#### Option 2: Environment Variables (Alternative)

If you prefer not to use AWS Parameter Store, you can still provide the credentials via environment variables:

**Never commit credentials to source control!** Instead, set them as environment variables:

```bash
# Set your Cloudflare credentials as environment variables for zsoftly.com
export TF_VAR_cloudflare_zone_id_zsoftly_com="your_zsoftly_com_zone_id"
export TF_VAR_cloudflare_api_token_zsoftly_com="your_api_token"

# Now run Terraform commands
terraform init
terraform plan
terraform apply
```

You can also create a `.env` file (make sure to add it to `.gitignore`):

```bash
# .env file
TF_VAR_cloudflare_zone_id="your_zone_id"
TF_VAR_cloudflare_api_token="your_api_token"
```

And then source it before running Terraform:

```bash
source .env
terraform apply
```

**Note:** We do not currently have a CI/CD pipeline for Cloudflare changes. These changes should be applied manually by developers with proper access.

## Configuration Steps

### 1. Terraform Side (Infrastructure)

1. Ensure you have AWS credentials configured to access the Parameter Store:
   ```bash
   # Test access to Parameter Store
   aws ssm get-parameter --name "/zsoftly/cloudflare/zsoftly_com/zone_id" --with-decryption --region ca-central-1
   ```

2. Apply the Terraform configuration:
   ```bash
   cd $HOME/zsoftly/aws-infra/aws/terraform/05_cloudflare/github
   terraform init
   terraform plan
   terraform apply
   ```

3. Wait for DNS propagation (can take up to 48 hours, but usually much quicker)

### 2. GitHub Repository Side

1. Go to the GitHub repository (zsoftly/zsoftly-services)
2. Navigate to Settings > Pages
3. Under "Custom domain", enter `docs.zsoftly.com`
4. Click Save
5. GitHub will create a file called `CNAME` in the root of your repository
6. Wait for GitHub to verify your domain
7. Once verified, check "Enforce HTTPS" for secure connections

## Troubleshooting

### DNS Issues

1. **DNS not propagating:**
   - Use `dig docs.zsoftly.com` to check if the CNAME record is visible
   - Try `nslookup docs.zsoftly.com` to verify DNS resolution
   - Check Cloudflare dashboard for any errors in the DNS records

2. **404 Page Not Found:**
   - Ensure the GitHub repository has GitHub Pages enabled
   - Verify the correct branch is set as the source for GitHub Pages
   - Check that the CNAME file exists in the repository

### HTTPS Issues

1. **Certificate errors:**
   - GitHub Pages can take several hours to issue a certificate
   - Verify that "Enforce HTTPS" is checked in GitHub Pages settings
   - Ensure Cloudflare SSL/TLS encryption mode is set to "Full" or "Full (strict)"

2. **Mixed content warnings:**
   - Update any hardcoded HTTP URLs in your documentation to HTTPS
   - Check for resources loaded from external HTTP sources

### Cloudflare Configuration

1. **DNS Only vs Proxied:**
   - We've configured the CNAME record as "DNS Only" (proxied = false) to bypass Cloudflare's proxy
   - This direct DNS approach avoids potential issues with GitHub Pages' HTTPS provisioning
   - If you want to use Cloudflare's proxy features, you can set `proxied = true` in main.tf, but note that TTL must be set to 1 for proxied records (our module handles this automatically)

2. **Page Rules:**
   - If you enable proxying in the future, consider adding Cloudflare Page Rules for the docs subdomain to customize caching behavior

### AWS Authentication Issues

If you encounter issues with Terraform state access:
- Verify you have the correct AWS credentials configured
- Check that your AWS user/role has permissions to access the S3 bucket
- Try running `aws s3 ls s3://zsoftly-poc-sandbox-terraform-cac1` to test your access

## Maintenance

- If you change the GitHub organization or repository name, update the CNAME value
- If you need to add more DNS records for other services, add them to the `additional_records` list in `main.tf`

## References

- [GitHub Pages Custom Domain Documentation](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site)
- [Cloudflare DNS Documentation](https://developers.cloudflare.com/dns/)
- [Terraform S3 Backend Documentation](https://www.terraform.io/docs/language/settings/backends/s3.html)

## Implementation Details

### Module Structure

The configuration uses a reusable Cloudflare DNS module:

```
Module path: ../module
GitHub configuration path: ./github
```

### Current Configuration

```hcl
module "cloudflare_dns" {
  source = "../module"

  zone_id              = coalesce(var.cloudflare_zone_id_zsoftly_com, data.aws_ssm_parameter.cloudflare_zone_id_zsoftly_com.value)
  cloudflare_api_token = coalesce(var.cloudflare_api_token_zsoftly_com, data.aws_ssm_parameter.cloudflare_api_token_zsoftly_com.value)
  
  records = []

  additional_records = [
    # GitHub Pages DNS record
    {
      name    = "docs.zsoftly.com"
      type    = "CNAME"
      content = "zsoftly.github.io"
      ttl     = 3600
      proxied = false  # Set to false to bypass Cloudflare proxy
    }
  ]
}
```