<!-- Paste this into README.md (GitHub renders most basic HTML). -->
<div>
  <h1>FIFA&nbsp;21 Player Archetypes &amp; Market Value Prediction</h1>

  <h2>Project Description</h2>
  <p>
    End-to-end machine learning analysis on FIFA&nbsp;21 player attributes to (1) discover skill-based player archetypes
    and (2) predict player market value. The workflow combines unsupervised segmentation (K-means) with supervised
    classification and regression (Conditional Inference Trees, SVM/SVR, Gradient Boosting).
  </p>

  <h2>General Summary</h2>
  <p>
    Players are clustered using six core skill ratings (pace, shooting, passing, dribbling, defending, physic) to derive
    interpretable archetypes independent of position labels. These archetypes and additional player attributes are then used
    to (a) classify “high-value” players (top 20% by market value) and (b) regress log-transformed market value.
  </p>

  <h2>Data</h2>
  <table>
    <thead>
      <tr>
        <th align="left">Item</th>
        <th align="left">Details</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td>Source file</td>
        <td><code>players_21.csv</code></td>
      </tr>
      <tr>
        <td>Unit of analysis</td>
        <td>Individual outfield players (goalkeepers excluded)</td>
      </tr>
      <tr>
        <td>Sample size</td>
        <td>16,653 players</td>
      </tr>
      <tr>
        <td>Feature set</td>
        <td>
          Core skills (6), overall &amp; potential, demographics (age/height/weight), reputation,
          weak foot / skill moves, preferred foot, primary position, and cluster label
        </td>
      </tr>
      <tr>
        <td>Targets</td>
        <td>
          <strong>Classification:</strong> high-value (top 20%)<br/>
          <strong>Regression:</strong> <code>log(1 + value_eur)</code>
        </td>
      </tr>
    </tbody>
  </table>

  <h2>Methodology</h2>
  <ol>
    <li>
      <strong>Preprocessing</strong>: filter out goalkeepers, select a conceptually motivated feature subset, log-transform
      market value to reduce skew, encode categoricals for model training.
    </li>
    <li>
      <strong>Unsupervised archetypes</strong>: K-means on standardized core skills; select <code>k = 5</code> via elbow + interpretability.
      Position is used only for post-hoc interpretation (not as clustering input).
    </li>
    <li>
      <strong>Supervised learning</strong>:
      <ul>
        <li><strong>Conditional Inference Tree (CIT)</strong> for interpretable baseline (classification + regression)</li>
        <li><strong>SVM</strong> with radial kernel for classification; <strong>SVR</strong> for regression</li>
        <li><strong>Gradient Boosting</strong> for classification, including a “no overall rating” ablation</li>
      </ul>
    </li>
    <li>
      <strong>Evaluation</strong>: 80/20 train-test split; classification via Accuracy and F1; regression via RMSE and MAE (on log value).
    </li>
  </ol>

  <h2>Key Findings</h2>

  <h3>1) Player Archetypes (K-means, k=5)</h3>
  <table>
    <thead>
      <tr>
        <th align="left">Archetype</th>
        <th align="left">Skill signature (high-level)</th>
        <th align="left">Typical roles (post-hoc)</th>
        <th align="left">Relative market value</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td>All-round players</td>
        <td>High across most/all skills</td>
        <td>Central &amp; defensive midfield</td>
        <td>Highest</td>
      </tr>
      <tr>
        <td>Defensive specialists</td>
        <td>High defending/physic, low attacking</td>
        <td>Centre-backs</td>
        <td>Lowest</td>
      </tr>
      <tr>
        <td>Pace-driven attackers</td>
        <td>Very high pace/shooting/dribbling, low defending</td>
        <td>Forwards / wide attackers</td>
        <td>Highest</td>
      </tr>
      <tr>
        <td>Defensive anchors</td>
        <td>Strong defending/physic, moderate passing/dribbling</td>
        <td>Full-backs / holding midfield</td>
        <td>Mid</td>
      </tr>
      <tr>
        <td>Attacking support players</td>
        <td>Moderate pace/dribbling, weaker defending/physic</td>
        <td>Attacking midfield / secondary forwards</td>
        <td>Lower</td>
      </tr>
    </tbody>
  </table>

  <h3>2) Classification Performance (High-value = top 20%)</h3>
  <table>
    <thead>
      <tr>
        <th align="left">Model</th>
        <th align="right">Accuracy</th>
        <th align="right">F1 (High)</th>
        <th align="left">Notes</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td>Conditional Inference Tree (CIT)</td>
        <td align="right">0.976</td>
        <td align="right">0.944</td>
        <td>Interpretable baseline; key splits driven by overall, potential, age</td>
      </tr>
      <tr>
        <td>SVM (RBF kernel)</td>
        <td align="right">High</td>
        <td align="right">High</td>
        <td>Strong non-linear classifier (grid search over C &amp; gamma)</td>
      </tr>
      <tr>
        <td>Gradient Boosting</td>
        <td align="right">0.998</td>
        <td align="right">0.994</td>
        <td>Best predictive performance; captures complex interactions</td>
      </tr>
      <tr>
        <td>Gradient Boosting (no overall rating)</td>
        <td align="right">0.982</td>
        <td align="right">0.957</td>
        <td>Ablation shows overall is a powerful summary statistic</td>
      </tr>
    </tbody>
  </table>

  <h3>3) Regression Performance (Predicting log market value)</h3>
  <table>
    <thead>
      <tr>
        <th align="left">Model</th>
        <th align="right">RMSE</th>
        <th align="right">MAE</th>
        <th align="left">Interpretation</th>
      </tr>
    </thead>
    <tbody>
      <tr>
        <td>Conditional Inference Tree (CIT)</td>
        <td align="right">0.088</td>
        <td align="right">0.055</td>
        <td>Best performance; captures hierarchical threshold effects</td>
      </tr>
      <tr>
        <td>Support Vector Regression (RBF)</td>
        <td align="right">0.129</td>
        <td align="right">0.101</td>
        <td>Worse fit than CIT for structured, rule-like valuation patterns</td>
      </tr>
      <tr>
        <td>Gradient Boosting (Gaussian)</td>
        <td align="right">Higher</td>
        <td align="right">Higher</td>
        <td>Did not outperform CIT on held-out test performance</td>
      </tr>
    </tbody>
  </table>

  <h2>Business Recommendations</h2>
  <ul>
    <li><strong>Scouting &amp; recruitment:</strong> Prioritize <em>overall rating</em>, <em>potential</em>, and <em>age</em> as primary valuation drivers.</li>
    <li><strong>Negotiation strategy:</strong> Use archetypes to benchmark pricing; all-round midfielders and pace-driven attackers command the highest values, while defensive specialists tend to be cheaper.</li>
    <li><strong>Talent development:</strong> Investments that raise overall rating and potential can materially increase expected market value.</li>
    <li><strong>Decision support:</strong> Prefer interpretable models (CIT) to communicate threshold effects (e.g., rating and age cutoffs) to non-technical stakeholders.</li>
  </ul>

  <h2>Repository Structure</h2>
  <ul>
    <li><code>fifa21_analysis_FINAL.R</code> — full pipeline: preprocessing, clustering, modelling, evaluation</li>
    <li><code>players_21.csv</code> — input dataset</li>
    <li><code>Final Report (PDF)</code> — written report with figures and discussion</li>
  </ul>
</div>
