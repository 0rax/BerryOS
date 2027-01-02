---
title: Log2Ram Setup
parent: Debian
grand_parent: Examples
nav_order: 2
permalink: /docs/examples/debian/log2ram/
redirect_from:
  - /docs/examples/log2ram/
---

# Log2Ram Setup

This example uses the upstream [Log2Ram APT repository](https://github.com/azlux/log2ram), with the
package preference recommended for Debian Trixie to avoid the distribution package's logrotate
issue. Replace the example password before deploying the image.

```yaml
{% include_relative user-data %}
```
