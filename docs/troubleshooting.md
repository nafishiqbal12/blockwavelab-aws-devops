# Troubleshooting log

Real problems I hit while building this, how I found the cause, and what fixed it.

<!--
Fill this in as you go. Write only things that actually happened to you.
Interviewers ask about this page more than any other part of the repo.

Template for each entry:

## <short title>

**What I saw:** the exact error or symptom (paste the message)
**How I narrowed it down:** commands you ran, what each one told you
**Cause:**
**Fix:** (link the commit)
**What I learned:**

Things that commonly come up with this setup, so you know where to look:
- Deploy step says the instance is not registered in SSM: check the instance
  profile is attached and the SG allows outbound 443.
- `docker pull` from ECR says "no basic auth credentials": the login step
  failed or the instance role is missing ECR read.
- OIDC "Not authorized to perform sts:AssumeRoleWithWebIdentity": the repo
  name or branch in the trust policy doesn't match.
- Site works on /, but refreshing /about gives 404: nginx try_files.
- Container starts and then exits on t3.micro: check `docker logs` and memory.
-->
