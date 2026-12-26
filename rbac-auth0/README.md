# Auth0 OIDC access for Kubernetes

This guide connects Auth0 users and groups to Kubernetes RBAC. Once configured, a user signs in through Auth0 with `kubelogin`, receives an OIDC token containing their Auth0 groups, and Kubernetes authorizes that user through the matching `ClusterRoleBinding`.

## What you will create

| Auth0 group | Kubernetes permission | Manifest |
|---|---|---|
| `k8s-readers` | Read selected resources with `get`, `list`, and `watch` | [`rbac-auth0/readonly.yaml`](rbac-auth0/readonly.yaml) |
| `k8s-deployers` | Create and apply selected resources | [`rbac-auth0/applier.yaml`](rbac-auth0/applier.yaml) |
| `k8s-resource-deleters` | Delete selected resources | [`rbac-auth0/deleter.yaml`](rbac-auth0/deleter.yaml) |

The Kubernetes API server is configured with the `auth0:` group prefix. Therefore, the Kubernetes subjects are `auth0:k8s-readers`, `auth0:k8s-deployers`, and `auth0:k8s-resource-deleters` even though the group names in Auth0 do not include that prefix.

> **Important:** These are `ClusterRoleBinding` resources, so the permissions apply across all namespaces. Setting a kubeconfig context namespace only sets the default namespace; it does not restrict access to that namespace. Use namespace-scoped `RoleBinding` resources instead if users must be limited to one namespace.

## Prerequisites

Install or have access to:

- Go installed and available on `PATH`.
- `kubectl` configured with an administrative identity.
- A Kubernetes cluster with OIDC enabled.
- [`kubelogin`](https://github.com/int128/kubelogin) installed and available on `PATH`.
- An Auth0 tenant and a Native Application using Authorization Code Flow with PKCE.
- The Auth0 client ID.

### Install Kind

If you are creating a local Kind cluster, install Kind with Go:

```powershell
go install sigs.k8s.io/kind@v0.33.0
```

Make sure your Go binary directory is on `PATH`, then verify the installation:

```powershell
kind version
```

### Install kubelogin from source

Clone the [`int128/kubelogin`](https://github.com/int128/kubelogin) repository, move into it, and install the executable:

```powershell
git clone https://github.com/int128/kubelogin.git
cd .\kubelogin\
go install .
```

The Go tool installs the `kubelogin` executable into your Go binary directory. Ensure that directory is on `PATH`, then verify it:

```powershell
kubelogin --version
```

Verify the remaining local tools:

```powershell
kubectl version --client
go version
```

## 1. Configure OIDC on the Kubernetes API server

The API server must validate tokens issued by the same Auth0 tenant and read groups from the same claim that Auth0 puts in the token.

This repository's Kind configuration is [`kind-auth0.yaml`](kind-auth0.yaml) and currently uses these settings:

```yaml
oidc-issuer-url: "https://YOUR_TENANT.us.auth0.com/"
oidc-client-id: "YOUR_CLIENT_ID"
oidc-username-claim: "sub"
oidc-groups-claim: "https://k8s.example.com/groups"
oidc-groups-prefix: "auth0:"
```

Replace the issuer URL and client ID with the values for your Auth0 application. The issuer URL must match the `iss` claim exactly, including the trailing slash when Auth0 provides one.

For Auth0, the groups claim is normally added with a **Post Login Action**. The claim must be a string array, for example:

```json
{
  "https://k8s.example.com/groups": [
    "k8s-readers",
    "k8s-deployers"
  ]
}
```

A Post Login Action can add the claim like this:

```javascript
exports.onExecutePostLogin = async (event, api) => {
  const namespace = "https://k8s.example.com/";
  const groups = event.user.app_metadata?.kubernetes_groups || [];

  api.idToken.setCustomClaim(`${namespace}groups`, groups);
  api.accessToken.setCustomClaim(`${namespace}groups`, groups);
};
```

Add the Action to the Login Flow and assign group values to each user through Auth0. The group values must exactly match the names used by the RBAC bindings:

- `k8s-readers`
- `k8s-deployers`
- `k8s-resource-deleters`

Do not put Kubernetes administrator privileges in a broad group. Create a separate, tightly controlled administrative process if cluster administration is required.

## 2. Create users and assign Auth0 groups

User creation happens in Auth0, not in Kubernetes.

1. Open **Auth0 Dashboard → User Management → Users**.
2. Select **Create User**.
3. Choose the connection your organization uses, such as Database or an enterprise connection.
4. Enter the user's email and a temporary password, or invite the user through your organization's identity provider.
5. Verify the user's email and complete any required MFA setup.
6. Assign the user to one or more application metadata groups, or use your organization's Auth0 groups/roles integration to produce the values in the groups claim.
7. Confirm that the Auth0 application is enabled for the user's connection.
8. Confirm that the application has the Post Login Action enabled.

A user may belong to more than one group. Kubernetes combines the permissions from every matching binding. For example, a user in both `k8s-deployers` and `k8s-resource-deleters` can create, update, and delete the resources covered by those two roles.

## 3. Apply the Kubernetes RBAC manifests

Run these commands with an administrator kubeconfig:

```powershell
kubectl apply -f .\rbac-auth0\readonly.yaml
kubectl apply -f .\rbac-auth0\applier.yaml
kubectl apply -f .\rbac-auth0\deleter.yaml
```

Or apply the complete directory:

```powershell
kubectl apply -f .\rbac-auth0\
```

Review the bindings:

```powershell
kubectl get clusterroles auth0-k8s-readonly auth0-k8s-applier auth0-k8s-resource-deleter
kubectl get clusterrolebindings auth0-k8s-readonly auth0-k8s-applier auth0-k8s-resource-deleter
```

## 4. Configure a user's kubeconfig

Each user needs a kubeconfig user entry that invokes `kubelogin`. The following example creates a credential named `john-auth0`.

Run this in PowerShell and replace the placeholders:

```powershell
kubectl config set-credentials john-auth0 `
  --exec-api-version=client.authentication.k8s.io/v1 `
  --exec-command=kubelogin `
  --exec-interactive-mode=IfAvailable `
  --exec-arg=get-token `
  --exec-arg=--oidc-issuer-url=https://YOUR_TENANT.us.auth0.com/ `
  --exec-arg=--oidc-client-id=YOUR_CLIENT_ID
```

The `john-auth0` name is only a local kubeconfig credential name. It does not need to match the Auth0 username. The identity Kubernetes sees comes from the token's `sub` claim, while authorization comes from the token's groups claim.

### Create the user's context

The cluster name must already exist in the user's kubeconfig. For a Kind cluster named `auth0-lab`, it is commonly `kind-auth0-lab`.

```powershell
kubectl config set-context john-development `
  --cluster=kind-auth0-lab `
  --user=john-auth0 `
  --namespace=development
```

If the `development` namespace does not exist, create it as an administrator first:

```powershell
kubectl create namespace development
```

### Select the context

```powershell
kubectl config use-context john-development
kubectl config current-context
kubectl config get-contexts
```

The selected context makes `development` the default namespace for commands that do not specify `-n`. It does **not** limit the ClusterRoleBinding to `development`; see the warning above.

## 5. Test the user's access

The first command opens the Auth0 login flow through `kubelogin` and caches the token locally.

```powershell
kubectl get pods
kubectl get deployments
kubectl get services
```

Check authorization explicitly:

```powershell
kubectl auth can-i get pods
kubectl auth can-i create deployments
kubectl auth can-i patch deployments
kubectl auth can-i delete deployments
```

Expected results depend on the user's Auth0 groups:

| User group | `get pods` | `create deployments` | `patch deployments` | `delete deployments` |
|---|---:|---:|---:|---:|
| `k8s-readers` | yes | no | no | no |
| `k8s-deployers` | yes | yes | yes | no |
| `k8s-resource-deleters` | yes | no | no | yes |

To test a particular namespace explicitly:

```powershell
kubectl auth can-i get pods -n development
kubectl auth can-i create deployments -n development
```

To inspect the authenticated identity and token claims, use the diagnostic options supported by your `kubelogin` version. The important values are:

- `iss`: must match `oidc-issuer-url`.
- `aud`: must match the configured client ID.
- `sub`: the Kubernetes username because `oidc-username-claim` is `sub`.
- `https://k8s.example.com/groups`: must contain the expected Auth0 group names.

## 6. Applying and deleting resources

The applier role supports the operations used by normal `kubectl apply` workflows:

- `get` to read the current object.
- `create` when the object does not exist.
- `patch` or `update` when the object already exists.

For example, a member of `k8s-deployers` can run:

```powershell
kubectl apply -n development -f .\manifests\my-deployment.yaml
```

The applier role does not include `delete`. A user must also be in `k8s-resource-deleters` to delete the covered resources:

```powershell
kubectl delete deployment my-app -n development
```

## Troubleshooting

### `Forbidden: User ... cannot ...`

Check the user's actual groups and confirm that the subject includes the API-server prefix:

```powershell
kubectl auth can-i get pods --as-group=auth0:k8s-readers
kubectl auth can-i create deployments --as-group=auth0:k8s-deployers
```

The binding must use `auth0:k8s-readers`, not only `k8s-readers`, because the API server is configured with `oidc-groups-prefix: "auth0:"`.

### The user can log in but has no Kubernetes permissions

Check each of the following:

1. The Auth0 token contains `https://k8s.example.com/groups`.
2. The claim is an array of strings, not a single comma-separated string.
3. The group names exactly match the RBAC subjects.
4. The Post Login Action is attached to the correct Auth0 Login Flow.
5. The Auth0 application and user's connection are enabled.
6. The token issuer, audience, and groups claim match the API-server flags.
7. The user is using the kubeconfig context that points to `john-auth0`.

### `kubelogin` is not found

Install `kubelogin` and ensure the executable is on `PATH`:

```powershell
kubelogin --version
Get-Command kubelogin
```

### The wrong namespace is used

Inspect and switch contexts:

```powershell
kubectl config get-contexts
kubectl config use-context john-development
kubectl config view --minify
```

Use `-n namespace-name` when a command should target a namespace other than the context default.

## Removing access

To remove a user's access, remove the user from the relevant Auth0 group. To remove an entire permission tier from the cluster, delete its binding:

```powershell
kubectl delete clusterrolebinding auth0-k8s-readonly
kubectl delete clusterrolebinding auth0-k8s-applier
kubectl delete clusterrolebinding auth0-k8s-resource-deleter
```

Deleting a binding removes access without deleting the `ClusterRole` itself. This makes it possible to re-enable the permission tier later by recreating or reapplying the corresponding manifest.
