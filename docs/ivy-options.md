## ivy\.hardening\.enable

Whether to enable custom service hardening\.

*Type:*
boolean

*Default:*

```nix
true
```

*Declared by:*
 - modules/base/hardening-profiles\.nix

## ivy\.hardening\.services

Attrset of service names mapped to profiles besides base

*Type:*
attribute set of list of (one of “lowPortBinding”, “needsInternet”, “needsProc”, “netAdmin”, “offline”, “preserveGUID”, “stateless”, “unManagedUsers”, “usesJIT”, “usesNspawn”)

*Default:*

```nix
{ }
```

*Declared by:*
 - modules/base/hardening-profiles\.nix

## ivy\.roles\.client\.enable

Whether to enable personal workstation role\.

*Type:*
boolean

*Default:*

```nix
false
```

*Example:*

```nix
true
```

*Declared by:*
 - modules/base/roles\.nix

## ivy\.roles\.relay\.enable

Whether to enable Public relay role\. Forwards traffic to the server…

*Type:*
boolean

*Default:*

```nix
false
```

*Example:*

```nix
true
```

*Declared by:*
 - modules/base/roles\.nix

## ivy\.roles\.server\.enable

Whether to enable home server role\. Hosts services and is not exposed to the internet…

*Type:*
boolean

*Default:*

```nix
false
```

*Example:*

```nix
true
```

*Declared by:*
 - modules/base/roles\.nix

## ivy\.roles\.server\.adblock\.enable

Whether to enable SteveP blacklist (full) into Unbound’s blocklist…

*Type:*
boolean

*Default:*

```nix
false
```

*Example:*

```nix
true
```

*Declared by:*
 - modules/base/roles\.nix

## ivy\.roles\.server\.cert-manager\.enable

Whether to enable automated Let’s Encrypt SSL certificates with acme-dns\.

*Type:*
boolean

*Default:*

```nix
false
```

*Example:*

```nix
true
```

*Declared by:*
 - modules/base/roles\.nix

## ivy\.user\.name

Primary user of this host\.

*Type:*
string

*Default:*

```nix
"non"
```

*Declared by:*
 - modules/base/users\.nix

## ivy\.zfs\.enable

Whether to enable Enable ZFS configuration\.

*Type:*
boolean

*Default:*

```nix
false
```

*Example:*

```nix
true
```

*Declared by:*
 - modules/base/zfs\.nix

