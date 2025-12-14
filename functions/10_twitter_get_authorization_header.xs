function twitter_get_authorization_header {
  input {
    json params?
  }

  stack {
    var $var_1 {
      value = $input.params|entries|sort:"key":"text":true
    }
  
    var $parts {
      value = []
    }
  
    foreach ($var_1) {
      each as $item {
        array.push $parts {
          value = '%s="%s"'
            |sprintf:$item.key:($item.value|url_encode_rfc3986)
        }
      }
    }
  
    var $signature_base {
      value = $parts|join:", "
    }
  }

  response = "OAuth %s"|sprintf:$signature_base
}