---
'@falkara/presentation': patch
---

`Color.shade` takes the largest chroma that sRGB holds for a color whose chroma has more than 5 decimal places as well. It could take one unit of the fifth place less.
