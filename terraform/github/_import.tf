# Adoption of resources GitHub created on its own.

# caketool's github-pages environment and its main policy came with Pages
# (build_type = "workflow"); see actions.tf.
import {
  to = github_repository_environment.caketool_pages
  id = "caketool:github-pages"
}

import {
  to = github_repository_environment_deployment_policy.caketool_pages_main
  id = "caketool:github-pages:45641369"
}
