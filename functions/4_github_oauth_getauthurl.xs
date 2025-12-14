// This creates the URL from your environment variables that you will use to send the user to for authentication
function github_oauth_getauthurl {
  input {
    text redirect_uri? filters=trim
  }

  stack {
    precondition ($env.github_oauth_client_id != "") {
      error = 'Please set your "github_oauth_client_id" environment variable.'
    }
  
    precondition ($env.github_oauth_secret != "") {
      error = 'Please set your "github_oauth_secret" environment variable.'
    }
  
    var $github_oauth_url {
      value = "https://github.com/login/oauth/authorize"
        |url_addarg:"redirect_uri":$input.redirect_uri
        |url_addarg:"scope":"user"
        |url_addarg:"client_id":$env.github_oauth_client_id
    }
  }

  response = $github_oauth_url
}