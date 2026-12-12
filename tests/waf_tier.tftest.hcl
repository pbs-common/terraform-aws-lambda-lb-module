# Plan-only tests for the WAF tier classification tag on the load balancer. The mocked provider
# means no AWS credentials are needed: run with `terraform test` from the repo root.

mock_provider "aws" {
  # The mock's random strings are not JSON, and IAM resources validate their policy documents.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  organization        = "example"
  environment         = "dev"
  product             = "tftest-lambda"
  owner               = "plops"
  repo                = "https://github.com/pbs/terraform-aws-lambda-lb-module.git"
  handler             = "main.lambda_handler"
  filename            = "./examples/basic/artifacts/deploy.zip"
  runtime             = "python3.12"
  layers              = []
  vpc_id              = "vpc-12345678"
  lb_subnets          = ["subnet-11111111", "subnet-22222222"]
  lambda_subnets      = ["subnet-33333333"]
  primary_hosted_zone = "example.com"
  acm_arn             = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
}

run "default_tier_is_protected" {
  command = plan
  assert {
    condition     = aws_lb.lb.tags["pbs:waf-tier"] == "protected"
    error_message = "The load balancer must carry pbs:waf-tier = protected by default."
  }
}

run "read_only_is_accepted" {
  command = plan
  variables {
    waf_tier = "read-only"
  }
  assert {
    condition     = aws_lb.lb.tags["pbs:waf-tier"] == "read-only"
    error_message = "The load balancer must carry the waf_tier it was given."
  }
}

run "other_values_are_refused" {
  command = plan
  variables {
    waf_tier = "unprotected"
  }
  expect_failures = [var.waf_tier]
}

run "caller_tags_cannot_override_the_tier" {
  command = plan
  variables {
    waf_tier = "read-only"
    tags     = { "pbs:waf-tier" = "bogus" }
  }
  assert {
    condition     = aws_lb.lb.tags["pbs:waf-tier"] == "read-only"
    error_message = "Caller tags must not override pbs:waf-tier."
  }
}
