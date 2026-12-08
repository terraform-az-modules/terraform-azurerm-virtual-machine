module "wrapper" {
  source      = "../"
  for_each    = var.items
  name        = try(each.value.name, each.key)
  environment = try(each.value.environment, var.defaults.environment, "")
  # Required by the root module; set per item or in defaults.
  resource_group_name = try(each.value.resource_group_name, var.defaults.resource_group_name)
  label_order         = try(each.value.label_order, var.defaults.label_order, ["name", "environment"])
}
