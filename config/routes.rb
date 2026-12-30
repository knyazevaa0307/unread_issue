# Plugin's routes
# See: https://guides.rubyonrails.org/routing.html

get 'issue_reads/count/:req', to: 'issue_reads#count'
get 'issues/:id/view_stats', to: 'issue_reads#view_stats', id: /\d+/, as: :issue_view_stats
