# Write the Ansible inventory file so Ansible knows which server to configure.

resource "local_file" "ansible_inventory" {
  filename = "${path.module}/../ansible/inventory/hosts.ini"

  content = templatefile("${path.module}/templates/inventory.tftpl", {
    host             = aws_instance.web.public_ip
    private_key_path = pathexpand(var.private_key_path)
  })
}
