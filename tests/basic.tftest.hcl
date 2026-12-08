# Unit tests with a mocked azurerm provider: no Azure credentials needed.
# Run: terraform init -backend=false && terraform test

mock_provider "azurerm" {
  mock_resource "azurerm_network_interface" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkInterfaces/nic-test"
    }
  }
  mock_resource "azurerm_public_ip" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/publicIPAddresses/pip-test"
    }
  }
  mock_resource "azurerm_linux_virtual_machine" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Compute/virtualMachines/vm-linux"
    }
  }
  mock_resource "azurerm_windows_virtual_machine" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Compute/virtualMachines/vm-windows"
    }
  }
  mock_resource "azurerm_managed_disk" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Compute/disks/disk-test"
    }
  }
  mock_resource "azurerm_key_vault_key" {
    defaults = {
      id                      = "https://kv-test.vault.azure.net/keys/key-test/00000000000000000000000000000000"
      versionless_id          = "https://kv-test.vault.azure.net/keys/key-test"
      resource_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.KeyVault/vaults/kv-test/keys/key-test"
      resource_versionless_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.KeyVault/vaults/kv-test/keys/key-test"
    }
  }
  mock_resource "azurerm_disk_encryption_set" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Compute/diskEncryptionSets/des-test"
    }
  }
  mock_resource "azurerm_recovery_services_vault" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.RecoveryServices/vaults/rsv-test"
    }
  }
}

mock_provider "tls" {}

variables {
  name                       = "core"
  environment                = "test"
  location                   = "centralus"
  resource_group_name        = "rg-test"
  subnet_id                  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/subnet1"
  network_security_group_id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-test"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.OperationalInsights/workspaces/law-test"
  key_vault_id               = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.KeyVault/vaults/kv-test"
  private_ip_addresses       = ["10.0.1.8"]
  vm_size                    = "Standard_B1s"
  admin_username             = "azureuser"
}

run "linux_vm" {
  command = plan

  variables {
    is_vm_linux     = true
    image_publisher = "Canonical"
    image_offer     = "0001-com-ubuntu-server-jammy"
    image_sku       = "22_04-lts-gen2"
    image_version   = "latest"
    data_disks = [
      {
        name                 = "disk1"
        disk_size_gb         = 60
        storage_account_type = "StandardSSD_LRS"
      }
    ]
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine.default) == 1
    error_message = "Expected one Linux VM."
  }

  assert {
    condition     = length(azurerm_windows_virtual_machine.win_vm) == 0
    error_message = "Expected no Windows VM when is_vm_linux is true."
  }

  assert {
    condition     = length(azurerm_managed_disk.data_disk) == 1
    error_message = "Expected one data disk."
  }
}

run "windows_vm" {
  command = plan

  variables {
    is_vm_windows   = true
    computer_name   = "win-core"
    admin_password  = "P@ssw0rd-for-plan-only-1"
    image_publisher = "MicrosoftWindowsServer"
    image_offer     = "WindowsServer"
    image_sku       = "2022-datacenter-azure-edition"
    image_version   = "latest"
  }

  assert {
    condition     = length(azurerm_windows_virtual_machine.win_vm) == 1
    error_message = "Expected one Windows VM."
  }

  assert {
    condition     = length(azurerm_linux_virtual_machine.default) == 0
    error_message = "Expected no Linux VM when is_vm_windows is true."
  }
}

run "disabled" {
  command = plan

  variables {
    enable      = false
    is_vm_linux = true
  }

  assert {
    condition     = length(azurerm_network_interface.default) == 0 && length(azurerm_linux_virtual_machine.default) == 0
    error_message = "enable = false must create nothing."
  }
}
