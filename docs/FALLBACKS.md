# Fallback paths

What to do when the primary path fails.

## F1 — `jitendhull` rate-limited hard (>24h no success)

```bash
cd /opt/oracle-tools/scripts/mosesman-occ/   # clone if missing
python3 setup_wizard.py                     # interactive config
python3 bot.py                              # foreground

# or via Docker if pollutes Python envs you care about:
docker compose up -d --build
docker logs -f oci-occ-fix
```

mosesman uses direct OCI API rather than Resource Manager, so it has
different rate-limit exposure.

## F2 — Both tools fail (>48h stuck)

Manual retry against OCI CLI directly:

```bash
# 1. List availability domains
oci iam availability-domain list   --compartment-id "$(oci iam tenancy get --query 'data.id' --raw-output)"   --query 'data[*].name' --raw-output

# 2. Get Ubuntu ARM image OCID for our region
oci compute image list   --compartment-id "$(oci iam tenancy get --query 'data.id' --raw-output)"   --operating-system "Canonical Ubuntu"   --shape "VM.Standard.A1.Flex"   --query 'data[0].id' --raw-output

# 3. Get subnet OCID
oci network subnet list   --compartment-id "$(oci iam tenancy get --query 'data.id' --raw-output)"   --vcn-id "$(oci network vcn list --compartment-id ... --query 'data[0].id' --raw-output)"   --query 'data[0].id' --raw-output

# 4. Loop create instance — rotate AD on each attempt
for AD in $(oci iam availability-domain list --compartment-id ...); do
  oci compute instance launch     --compartment-id "$(oci iam tenancy get --query 'data.id' --raw-output)"     --availability-domain "$AD"     --shape "VM.Standard.A1.Flex"     --shape-config '{"ocpus":2,"memoryInGBs":12}'     --image-id "$UBUNTU_ARM_OCID"     --subnet-id "$SUBNET_OCID"     --assign-public-ip true     --metadata "{"ssh_authorized_keys":"$(cat /opt/oracle-tools/keys/oracle-arm-ed25519.pub)"}"     --display-name "oracle-arm-1"
  if [[ $? -eq 0 ]]; then break; fi
  sleep 30
done
```

Manual = full control, fewer abstractions, but more boilerplate.

## F3 — Region choice was wrong (home region stuck)

You can't change home region after signup. Workarounds:

1. Cancel Oracle account — Oracle support usually does it within 24h
2. Re-register with new email + new CC + new home region
3. Use the original (sub-optimal) region, accept latency

We document this because it's irreversible. Pick wisely at signup.

## F4 — CC rejected

- Card-not-real-name? Use real card matching billing address
- Card-issued-in-restricted-country? Try Privacy.com (US), Revolut
  virtual, or Wise (international). All variable success.
- Card-prepaid? Oracle explicitly rejects prepaid in some countries
- Card-debit? ~50/50 — try credit first

If all fails: use a friend/relative's card with their consent. The
account belongs to whoever's name matches; you can still use the VM
once provisioned.

## F5 — PAYG upgrade stuck >7 days

Oracle support is reachable at https://cloud.oracle.com/contact
Choose "Account upgrade" issue type. Usually responds within 24h.

## F6 — DNS / Tailscale problems after capacity hit

If Tailscale fails to bring ARM into the mesh:
- Force-rejoin with `sudo tailscale up --ssh --force-reauth`
- Check you're logged into the same Tailscale account on both nodes
- Check ACLs at https://login.tailscale.com/admin/acls/

If SSH via public IP fails (50mbps throttle):
- Use Tailscale 100.x.x.x directly
- Or do pacenter config to prefer tailnet
