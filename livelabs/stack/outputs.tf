output "instance_public_ip" {
  value = oci_core_instance.workshop.public_ip
}

output "remote_desktop" {
  description = "Single-click noVNC desktop URL."
  value = format("http://%s/livelabs/vnc.html?password=%s&resize=scale&quality=9&autoconnect=true&reconnect=true",
    oci_core_instance.workshop.public_ip,
    random_string.vncpwd.result,
  )
  depends_on = [time_sleep.wait_for_desktop]
}

output "workshop_notes" {
  value = local.build_from_source ? format(
    "Building from source (about 30 minutes). The desktop URL works once the build finishes; follow it with: ssh opc@%s sudo tail -f /var/log/ffa-build.log",
    oci_core_instance.workshop.public_ip,
    ) : format("%s, %d OCPUs, %d GB memory. Open the remote desktop URL; run ffa-status in a terminal to check the services.",
    var.instance_shape, var.instance_ocpus, var.instance_memory_gbs,
  )
}
