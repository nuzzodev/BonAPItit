// app/javascript/application.js
import "@hotwired/turbo-rails";
import "controllers";
import * as bootstrap from "bootstrap";

window.bootstrap = bootstrap;

import Chart from "chart.js/auto";
import "chartkick";
window.Chart = Chart;
