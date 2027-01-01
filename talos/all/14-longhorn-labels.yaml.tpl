{{ if ne .Node.Host "55-sedna" }}
---
apiVersion: v1alpha1
kind: KubeNodeConfig
labels:
  node.longhorn.io/create-default-disk: "config"
annotations:
  node.longhorn.io/default-disks-config: |
    [
      {
        "name": "longhorn-v2",
        "allowScheduling": true,
        "diskType": "block",
        "path": "/dev/disk/by-partlabel/r-longhorn-data",
        "tags": [
          "fast",
          "v2"
        ]
      }
    ]

{{ end }}
