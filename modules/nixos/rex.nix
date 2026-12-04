{vars, ...}: {
  # Keep the personal Rex server (and its sessions) alive across logouts.
  users.users.${vars.username}.linger = true;
}
